import 'package:json_annotation/json_annotation.dart';

part 'hugging_face_dto.g.dart';

/// One search result from `GET /api/models`.
@JsonSerializable(createToJson: false)
class HfModelDto {
  const HfModelDto({
    required this.id,
    this.downloads = 0,
    this.likes = 0,
    this.pipelineTag,
    this.createdAt,
    this.tags = const [],
  });

  factory HfModelDto.fromJson(Map<String, dynamic> json) =>
      _$HfModelDtoFromJson(json);

  /// The repository id, e.g. `unsloth/Qwen3-4B-GGUF`.
  final String id;

  /// Downloads in the last 30 days.
  @JsonKey(defaultValue: 0)
  final int downloads;

  @JsonKey(defaultValue: 0)
  final int likes;

  /// The task, e.g. `text-generation` or `image-text-to-text`.
  @JsonKey(name: 'pipeline_tag')
  final String? pipelineTag;

  final DateTime? createdAt;

  @JsonKey(defaultValue: <String>[])
  final List<String> tags;
}

/// One entry from `GET /api/models/{id}/tree/main?recursive=true`.
@JsonSerializable(createToJson: false)
class HfFileDto {
  const HfFileDto({required this.type, required this.path, this.size = 0});

  factory HfFileDto.fromJson(Map<String, dynamic> json) =>
      _$HfFileDtoFromJson(json);

  /// `file` or `directory`.
  final String type;

  /// The path from the repository root, e.g. `BF16/model-00001-of-00002.gguf`.
  final String path;

  /// Size in bytes; 0 for directories.
  @JsonKey(defaultValue: 0)
  final int size;

  bool get isFile => type == 'file';
}
