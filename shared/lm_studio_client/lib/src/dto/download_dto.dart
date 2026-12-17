import 'package:json_annotation/json_annotation.dart';

part 'download_dto.g.dart';

/// The body of `POST /api/v1/models/download`.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class DownloadModelRequestDto {
  const DownloadModelRequestDto({required this.model, this.quantization});

  factory DownloadModelRequestDto.fromJson(Map<String, dynamic> json) =>
      _$DownloadModelRequestDtoFromJson(json);

  Map<String, dynamic> toJson() => _$DownloadModelRequestDtoToJson(this);

  /// An LM Studio catalog id (`ibm/granite-4-micro`) or a Hugging Face URL
  /// (`https://huggingface.co/unsloth/Qwen3-4B-GGUF`).
  final String model;

  /// The quantization to download, e.g. `Q4_K_M`. Only applies to Hugging
  /// Face URLs.
  final String? quantization;
}

/// A download job, as returned by `POST /api/v1/models/download` and
/// `GET /api/v1/models/download/status/{job_id}`.
///
/// UNVERIFIED: `job_id`, `status` and the status values come from the LM
/// Studio docs; the byte counter and error field names could not be checked
/// against the docs or a live server. Parsing is hand-written and tolerant
/// on purpose: it accepts the likely names, and a missing counter only
/// leaves the progress bar indeterminate instead of failing the download.
class DownloadJobDto {
  const DownloadJobDto({
    required this.status,
    this.jobId,
    this.totalBytes,
    this.downloadedBytes,
    this.error,
  });

  /// Returns null when [json] has no `status` string.
  static DownloadJobDto? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final status = json['status'];
    if (status is! String) return null;
    return DownloadJobDto(
      status: status,
      jobId: switch (json['job_id']) {
        final String id when id.isNotEmpty => id,
        final int id => '$id',
        _ => null,
      },
      totalBytes: _firstInt(json, const [
        'total_size_bytes',
        'total_bytes',
        'size_bytes',
      ]),
      downloadedBytes: _firstInt(json, const [
        'downloaded_bytes',
        'completed_bytes',
      ]),
      error: switch (json['error']) {
        // LM Studio's key errors can echo part of a token, so their text is
        // never kept.
        {'code': 'invalid_api_key'} => keyRejectedError,
        final String text when text.isNotEmpty => text,
        {'message': final String text} when text.isNotEmpty => text,
        _ => null,
      },
    );
  }

  static const statusDownloading = 'downloading';
  static const statusPaused = 'paused';
  static const statusCompleted = 'completed';
  static const statusFailed = 'failed';

  /// Answered instead of a job when the model is already on disk.
  static const statusAlreadyDownloaded = 'already_downloaded';

  /// The [error] of a job whose error has the `invalid_api_key` code, in
  /// place of the server's text.
  static const keyRejectedError =
      'The download was refused because an API key was rejected.';

  final String status;

  /// The job to poll. Absent when there is nothing to download.
  final String? jobId;

  final int? totalBytes;
  final int? downloadedBytes;

  /// Why the job failed, when the server says.
  final String? error;

  bool get isCompleted =>
      status == statusCompleted || status == statusAlreadyDownloaded;

  bool get isFailed => status == statusFailed;

  static int? _firstInt(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      if (json[key] case final num value) return value.toInt();
    }
    return null;
  }
}
