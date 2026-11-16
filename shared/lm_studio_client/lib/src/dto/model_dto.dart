import 'package:json_annotation/json_annotation.dart';

part 'model_dto.g.dart';

/// The configuration a model instance was loaded with.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class LoadConfigDto {
  const LoadConfigDto({this.contextLength, this.parallel});

  factory LoadConfigDto.fromJson(Map<String, dynamic> json) =>
      _$LoadConfigDtoFromJson(json);

  Map<String, dynamic> toJson() => _$LoadConfigDtoToJson(this);

  /// The context length in tokens.
  final int? contextLength;

  /// The number of parallel slots, as reported by the server.
  final int? parallel;
}

/// A loaded instance of a model.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class LoadedInstanceDto {
  const LoadedInstanceDto({this.id, this.config});

  factory LoadedInstanceDto.fromJson(Map<String, dynamic> json) =>
      _$LoadedInstanceDtoFromJson(json);

  Map<String, dynamic> toJson() => _$LoadedInstanceDtoToJson(this);

  /// The instance id, e.g. `qwen/qwen3.5-9b` or `qwen/qwen3.5-9b:2`.
  final String? id;

  final LoadConfigDto? config;
}

/// What a model can do.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class ModelCapabilitiesDto {
  const ModelCapabilitiesDto({this.vision, this.trainedForToolUse});

  factory ModelCapabilitiesDto.fromJson(Map<String, dynamic> json) =>
      _$ModelCapabilitiesDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ModelCapabilitiesDtoToJson(this);

  final bool? vision;
  final bool? trainedForToolUse;
}

/// A quantization description.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class QuantizationDto {
  const QuantizationDto({this.name, this.bitsPerWeight});

  factory QuantizationDto.fromJson(Map<String, dynamic> json) =>
      _$QuantizationDtoFromJson(json);

  Map<String, dynamic> toJson() => _$QuantizationDtoToJson(this);

  final String? name;
  final num? bitsPerWeight;
}

/// A model, as returned by `GET /api/v1/models`.
///
/// Only [key] and [type] are required: the native API is versioned loosely,
/// so every other field tolerates being absent.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class LmStudioModelDto {
  const LmStudioModelDto({
    required this.key,
    required this.type,
    this.publisher,
    this.displayName,
    this.architecture,
    this.quantization,
    this.sizeBytes,
    this.paramsString,
    this.loadedInstances = const [],
    this.maxContextLength,
    this.format,
    this.capabilities,
  });

  factory LmStudioModelDto.fromJson(Map<String, dynamic> json) =>
      _$LmStudioModelDtoFromJson(json);

  Map<String, dynamic> toJson() => _$LmStudioModelDtoToJson(this);

  /// The model key, e.g. `qwen/qwen3.5-9b`.
  final String key;

  /// `llm` or `embedding`, or another value the server uses for a chat model.
  final String type;

  final String? publisher;
  final String? displayName;
  final String? architecture;
  final QuantizationDto? quantization;
  final int? sizeBytes;
  final String? paramsString;

  /// The instances currently loaded; empty when the model is not loaded.
  final List<LoadedInstanceDto> loadedInstances;

  final int? maxContextLength;
  final String? format;
  final ModelCapabilitiesDto? capabilities;

  /// Whether at least one instance of the model is loaded.
  bool get isLoaded => loadedInstances.isNotEmpty;
}

/// The body of `POST /api/v1/models/load`.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class LoadModelRequestDto {
  const LoadModelRequestDto({required this.model, this.contextLength});

  factory LoadModelRequestDto.fromJson(Map<String, dynamic> json) =>
      _$LoadModelRequestDtoFromJson(json);

  Map<String, dynamic> toJson() => _$LoadModelRequestDtoToJson(this);

  /// The model key to load.
  final String model;

  /// The context length to load the model with.
  final int? contextLength;
}

/// The response of `POST /api/v1/models/load`.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class LoadModelResponseDto {
  const LoadModelResponseDto({
    required this.instanceId,
    this.type,
    this.loadTimeSeconds,
    this.status,
    this.loadConfig,
  });

  factory LoadModelResponseDto.fromJson(Map<String, dynamic> json) =>
      _$LoadModelResponseDtoFromJson(json);

  Map<String, dynamic> toJson() => _$LoadModelResponseDtoToJson(this);

  final String? type;

  /// The id of the new instance.
  final String instanceId;

  final num? loadTimeSeconds;
  final String? status;
  final LoadConfigDto? loadConfig;
}

/// The body of `POST /api/v1/models/unload`.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class UnloadModelRequestDto {
  const UnloadModelRequestDto({required this.instanceId});

  factory UnloadModelRequestDto.fromJson(Map<String, dynamic> json) =>
      _$UnloadModelRequestDtoFromJson(json);

  Map<String, dynamic> toJson() => _$UnloadModelRequestDtoToJson(this);

  final String instanceId;
}

/// The response of `POST /api/v1/models/unload`.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class UnloadModelResponseDto {
  const UnloadModelResponseDto({this.instanceId});

  factory UnloadModelResponseDto.fromJson(Map<String, dynamic> json) =>
      _$UnloadModelResponseDtoFromJson(json);

  Map<String, dynamic> toJson() => _$UnloadModelResponseDtoToJson(this);

  final String? instanceId;
}
