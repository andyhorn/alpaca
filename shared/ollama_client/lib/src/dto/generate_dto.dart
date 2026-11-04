import 'package:json_annotation/json_annotation.dart';

part 'generate_dto.g.dart';

/// A request to `POST /api/generate`.
@JsonSerializable(fieldRename: FieldRename.snake)
class GenerateRequestDto {
  const GenerateRequestDto({
    required this.model,
    required this.prompt,
    this.images,
    this.stream = true,
  });

  factory GenerateRequestDto.fromJson(Map<String, dynamic> json) =>
      _$GenerateRequestDtoFromJson(json);

  Map<String, dynamic> toJson() => _$GenerateRequestDtoToJson(this);

  final String model;
  final String prompt;

  /// Base64-encoded images, for multimodal models.
  final List<String>? images;
  final bool stream;
}

/// A chunk streamed by `POST /api/generate`.
@JsonSerializable(fieldRename: FieldRename.snake)
class GenerateChunkDto {
  const GenerateChunkDto({
    required this.model,
    required this.response,
    required this.done,
    this.doneReason,
  });

  factory GenerateChunkDto.fromJson(Map<String, dynamic> json) =>
      _$GenerateChunkDtoFromJson(json);

  Map<String, dynamic> toJson() => _$GenerateChunkDtoToJson(this);

  final String model;
  final String response;
  final bool done;
  final String? doneReason;
}
