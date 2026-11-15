import 'dart:async';

import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_domain/models_domain.dart';

import '../mappers/lm_studio_model_mapper.dart';

/// The LM Studio implementation of [ModelRepository].
///
/// It lists, loads, unloads and downloads models. LM Studio has no delete
/// endpoint, so [deleteModel] throws [UnsupportedError]; [capabilities]
/// says so.
///
/// Downloads run on the server as jobs that this repository polls. LM
/// Studio has no cancel endpoint, so cancelling the progress stream only
/// stops watching; [capabilities] reports `canCancelPull: false`.
class LmStudioModelRepository implements ModelRepository {
  LmStudioModelRepository(
    this._client, {
    this.pollInterval = defaultPollInterval,
  });

  final LmStudioClient _client;

  /// How long to wait between download status checks.
  final Duration pollInterval;

  static const defaultPollInterval = Duration(seconds: 1);

  @override
  ModelCapabilities get capabilities => const ModelCapabilities(
    canPull: true,
    canDelete: false,
    canManageLoad: true,
    canCancelPull: false,
  );

  static const _mapper = LmStudioModelMapper();

  @override
  Future<List<OllamaModel>> listModels() async {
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
      quantization: quantization,
    );
  }

  @override
  Future<void> deleteModel(String name) {
    throw UnsupportedError('LM Studio does not support deleting models.');
  }

  /// Starts a download job and polls it until it completes or fails.
  ///
  /// Emits one progress event per poll, then a `success` event, then
  /// closes. A failed job or request is emitted as an error.
  Stream<PullProgress> _download(String model, {String? quantization}) {
    late final StreamController<PullProgress> controller;
    var cancelled = false;

    Future<void> run() async {
      try {
        var job = await _client.downloadModel(
          model,
          quantization: quantization,
        );
        while (!cancelled) {
          if (job.isFailed) {
            throw LmStudioApiException(
              job.error ?? 'LM Studio could not download $model.',
            );
          }
          if (job.isCompleted) {
            controller.add(const PullProgress(status: 'success'));
            break;
          }
          final jobId = job.jobId;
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
          await Future<void>.delayed(pollInterval);
          if (cancelled) break;
          job = await _client.downloadStatus(jobId);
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
}
