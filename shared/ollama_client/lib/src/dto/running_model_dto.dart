import 'package:json_annotation/json_annotation.dart';

part 'running_model_dto.g.dart';

/// A model currently loaded in memory, as returned by `GET /api/ps`.
@JsonSerializable(fieldRename: FieldRename.snake)
class RunningModelDto {
  const RunningModelDto({
    required this.name,
    required this.model,
    this.contextLength,
  });

  factory RunningModelDto.fromJson(Map<String, dynamic> json) =>
      _$RunningModelDtoFromJson(json);

  Map<String, dynamic> toJson() => _$RunningModelDtoToJson(this);

  /// The model name, e.g. `llama3:latest`.
  final String name;

  /// The model identifier as known to the server.
  final String model;

  /// The context window the model was loaded with, in tokens. Absent on
  /// servers that do not report it.
  final int? contextLength;
}
