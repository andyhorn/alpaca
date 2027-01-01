import 'dart:async';

import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_domain/models_domain.dart';

import '../mappers/lm_studio_model_mapper.dart';

/// The LM Studio implementation of [ModelRepository].
///
/// It lists, loads, unloads, downloads and deletes models.
///
/// Downloads run on the server as jobs that this repository polls. LM
/// Studio has no cancel endpoint, so cancelling the progress stream only
/// stops watching.
class LmStudioModelRepository implements ModelRepository {
  LmStudioModelRepository(
    this._client, {
    this.pollInterval = defaultPollInterval,
    this.maxPollFailures = defaultMaxPollFailures,
    this.listedPollInterval = defaultListedPollInterval,
    this.listedMaxWait = defaultListedMaxWait,
  });

  final LmStudioClient _client;

  /// How long to wait between download status checks.
  final Duration pollInterval;

  /// How many status checks in a row may fail to reach the server before
  /// the download is reported as failed. The job keeps running on the
  /// server meanwhile, so a short network drop must not end tracking.
  final int maxPollFailures;

  /// How long to wait between listings while a finished download's model
  /// is not listed yet.
  final Duration listedPollInterval;

  /// The longest to wait for a finished download's model to be listed
  /// before reporting success anyway. It is checked between listings, so
  /// the wait can run over by one listing request. On 2026-12-17 the model
  /// was listed somewhere between 0 and 24 s after `completed`; the exact
  /// delay is unknown.
  final Duration listedMaxWait;

  static const defaultPollInterval = Duration(seconds: 1);
  static const defaultListedPollInterval = Duration(milliseconds: 500);
  static const defaultListedMaxWait = Duration(seconds: 30);
  static const defaultMaxPollFailures = 5;

  static const _mapper = LmStudioModelMapper();

  @override
  Future<List<Model>> listModels() async {
    final dtos = await _client.listModels();
    return [for (final dto in dtos) _mapper.fromDto(dto)];
  }

  /// The load response only echoes its config when asked to, so the context
  /// length comes from a re-list, which shows what the server really holds.
  @override
  Future<ModelInstance> loadModel(String name, int contextLength) async {
    final response = await _client.loadModel(
      name,
      contextLength: contextLength,
    );
    final instanceId = response.instanceId;
    final models = await listModels();
    final instances = [for (final model in models) ...model.instances];
    final listed = instances.where((instance) => instance.id == instanceId);
    return ModelInstance(
      id: instanceId,
      contextLength: listed.firstOrNull?.contextLength,
    );
  }

  @override
  Future<void> unloadModel(String instanceId) async {
    await _client.unloadModel(instanceId);
  }

  /// Refuses to delete a loaded model, so a delete racing a load cannot
  /// remove files out from under a running instance. The check re-lists
  /// first, because the caller's view of the list may be stale; a model
  /// that is not listed at all is already gone, so the delete is a no-op.
  @override
  Future<void> deleteModel(String name) async {
    final models = await listModels();
    final model = models.where((candidate) => candidate.name == name).firstOrNull;
    if (model == null) return;
    if (model.instances.isNotEmpty) {
      throw ModelInUseException(
        '$name is loaded. Unload it before deleting it.',
      );
    }
    await _client.deleteModel(name);
  }

  /// [name] is an LM Studio catalog id, such as `ibm/granite-4-micro`.
  @override
  Stream<PullProgress> pullModel(String name) => _download(name);

  @override
  Stream<PullProgress> pullFromHuggingFace(
    String repoId, {
    String? quantization,
  }) {
    return _download(
      'https://huggingface.co/$repoId',
      quantization: quantization?.replaceFirst(_dynamicPrefix, ''),
    );
  }

  /// LM Studio names Unsloth Dynamic quantizations without the `UD-` prefix
  /// and answers 404 `model_not_found` for the prefixed label.
  static final _dynamicPrefix = RegExp('^UD-', caseSensitive: false);

  /// Starts a download job and polls it until it completes or fails.
  ///
  /// Emits one progress event per poll, then a `success` event, then
  /// closes. When the job completes, a `finishing` event is emitted and
  /// `success` waits until a model that was not listed before the download
  /// shows up, or [listedMaxWait] passes.
  /// A failed job is emitted as an error, and so is a status check the
  /// server answers with an error. Checks that cannot reach the server are
  /// retried up to [maxPollFailures] times in a row first.
  ///
  /// Any other status, `paused` included, keeps polling: the job may resume.
  /// The stream is cancelled when the models screen closes; the server keeps
  /// downloading.
  Stream<PullProgress> _download(String model, {String? quantization}) {
    late final StreamController<PullProgress> controller;
    var cancelled = false;

    Future<void> run() async {
      try {
        final listedBefore = await _listedKeys();
        if (cancelled) return;
        var job = await _client.downloadModel(
          model,
          quantization: quantization,
        );
        // Status replies may leave the id out, so the one from the start
        // response is kept.
        final startedId = job.jobId;
        while (!cancelled) {
          if (job.isFailed) {
            throw LmStudioApiException(
              job.error ?? 'LM Studio could not download $model.',
            );
          }
          if (job.isCompleted) {
            if (job.status != DownloadJobDto.statusAlreadyDownloaded) {
              controller.add(
                PullProgress(
                  status: PullProgress.statusFinishing,
                  digest: job.jobId ?? startedId,
                  total: job.totalBytes,
                  completed: job.totalBytes,
                ),
              );
              await _waitUntilListed(listedBefore, () => cancelled);
            }
            if (cancelled) break;
            controller.add(const PullProgress(status: 'success'));
            break;
          }
          final jobId = job.jobId ?? startedId;
          if (jobId == null) {
            throw const LmStudioApiException(
              'LM Studio started a download without a job id to follow.',
            );
          }
          controller.add(
            PullProgress(
              status: job.status,
              digest: jobId,
              total: job.totalBytes,
              completed: job.downloadedBytes,
            ),
          );
          final next = await _poll(jobId, () => cancelled);
          if (next == null) break;
          job = next;
        }
      } catch (error) {
        if (!cancelled) controller.addError(error);
      }
      if (!cancelled) await controller.close();
    }

    controller = StreamController<PullProgress>(
      onListen: () => unawaited(run()),
      onCancel: () => cancelled = true,
    );
    return controller.stream;
  }

  /// Waits [pollInterval], then reads [jobId]'s status, retrying checks
  /// that cannot reach the server. Null when [isCancelled] turns true.
  Future<DownloadJobDto?> _poll(
    String jobId,
    bool Function() isCancelled,
  ) async {
    var failures = 0;
    while (true) {
      await Future<void>.delayed(pollInterval);
      if (isCancelled()) return null;
      try {
        return await _client.downloadStatus(jobId);
      } on LmStudioNetworkException {
        failures++;
        if (failures >= maxPollFailures) rethrow;
      }
    }
  }

  Future<Set<String>> _listedKeys() async {
    final dtos = await _client.listModels();
    return {for (final dto in dtos) dto.key};
  }

  /// LM Studio can report a download job as `completed` while
  /// `GET /api/v1/models` still omits the new model, so a refresh right
  /// after would miss it. A listing that cannot be read ends the wait: the
  /// download already finished.
  Future<void> _waitUntilListed(
    Set<String> listedBefore,
    bool Function() isCancelled,
  ) async {
    final elapsed = Stopwatch()..start();
    while (!isCancelled()) {
      try {
        final listed = await _listedKeys();
        if (listed.any((key) => !listedBefore.contains(key))) return;
      } on LmStudioException {
        return;
      }
      if (elapsed.elapsed >= listedMaxWait) return;
      await Future<void>.delayed(listedPollInterval);
    }
  }
}
