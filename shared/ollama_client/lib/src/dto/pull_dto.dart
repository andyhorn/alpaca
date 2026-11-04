import 'package:json_annotation/json_annotation.dart';

part 'pull_dto.g.dart';

/// A request to download a model from the registry (`POST /api/pull`).
@JsonSerializable(fieldRename: FieldRename.snake)
class PullRequestDto {
  const PullRequestDto({required this.model, this.stream = true});

  factory PullRequestDto.fromJson(Map<String, dynamic> json) =>
      _$PullRequestDtoFromJson(json);

  Map<String, dynamic> toJson() => _$PullRequestDtoToJson(this);

  /// The model to download, e.g. `llama3` or `mistral:7b`.
  final String model;

  final bool stream;
}

/// A progress event streamed by `POST /api/pull`.
///
/// Byte-based counters: [total]/[completed] are the download size in bytes
/// for the current digest.
@JsonSerializable(fieldRename: FieldRename.snake)
class PullProgressDto {
  const PullProgressDto({
    this.status,
    this.digest,
    this.total,
    this.completed,
    this.error,
  });

  factory PullProgressDto.fromJson(Map<String, dynamic> json) =>
      _$PullProgressDtoFromJson(json);

  Map<String, dynamic> toJson() => _$PullProgressDtoToJson(this);

  /// The current step, e.g. `pulling manifest`, `downloading`, `success`.
  /// Absent on error events.
  final String? status;

  /// The digest being downloaded, while downloading or verifying.
  final String? digest;

  /// The total size in bytes of the current digest.
  final int? total;

  /// The completed bytes of the current digest.
  final int? completed;

  /// Present when the pull failed; the client surfaces this as an
  /// [OllamaApiException](../errors/errors.dart).
  final String? error;

  /// True when the pull finished successfully.
  bool get isComplete => status == 'success';
}
