import 'package:json_annotation/json_annotation.dart';

part 'version_dto.g.dart';

/// The server's version report (`GET /api/version`).
@JsonSerializable()
class OllamaVersionDto {
  const OllamaVersionDto({required this.version});

  factory OllamaVersionDto.fromJson(Map<String, dynamic> json) =>
      _$OllamaVersionDtoFromJson(json);

  Map<String, dynamic> toJson() => _$OllamaVersionDtoToJson(this);

  /// The Ollama server version, e.g. `0.40.11`.
  final String version;
}
