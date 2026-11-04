import 'package:json_annotation/json_annotation.dart';

import 'ollama_timestamp.dart';

part 'model_dto.g.dart';

/// Details about an Ollama model, as returned by `GET /api/tags`.
@JsonSerializable(fieldRename: FieldRename.snake)
class ModelDetailsDto {
  const ModelDetailsDto({
    this.parentModel,
    this.format,
    this.family,
    this.families,
    this.parameterSize,
    this.quantizationLevel,
  });

  factory ModelDetailsDto.fromJson(Map<String, dynamic> json) =>
      _$ModelDetailsDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ModelDetailsDtoToJson(this);

  final String? parentModel;
  final String? format;
  final String? family;
  final List<String>? families;
  final String? parameterSize;
  final String? quantizationLevel;
}

/// An Ollama model, as returned by `GET /api/tags`.
@JsonSerializable(fieldRename: FieldRename.snake)
class OllamaModelDto {
  const OllamaModelDto({
    required this.name,
    required this.model,
    required this.modifiedAt,
    required this.size,
    required this.digest,
    this.details,
  });

  factory OllamaModelDto.fromJson(Map<String, dynamic> json) =>
      _$OllamaModelDtoFromJson(json);

  Map<String, dynamic> toJson() => _$OllamaModelDtoToJson(this);

  /// The model name, e.g. `llama3:latest`.
  final String name;

  /// The model identifier as known to the server.
  final String model;

  /// The last time the model was modified.
  @OllamaTimestampConverter()
  final DateTime modifiedAt;

  /// The model size in bytes.
  final int size;

  /// The manifest digest.
  final String digest;

  /// Details about the model, when the server provides them.
  final ModelDetailsDto? details;
}
