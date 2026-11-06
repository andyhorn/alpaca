// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LoadConfigDto _$LoadConfigDtoFromJson(Map<String, dynamic> json) =>
    LoadConfigDto(
      contextLength: (json['context_length'] as num?)?.toInt(),
      parallel: (json['parallel'] as num?)?.toInt(),
    );

Map<String, dynamic> _$LoadConfigDtoToJson(LoadConfigDto instance) =>
    <String, dynamic>{
      'context_length': ?instance.contextLength,
      'parallel': ?instance.parallel,
    };

LoadedInstanceDto _$LoadedInstanceDtoFromJson(Map<String, dynamic> json) =>
    LoadedInstanceDto(
      id: json['id'] as String?,
      config: json['config'] == null
          ? null
          : LoadConfigDto.fromJson(json['config'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$LoadedInstanceDtoToJson(LoadedInstanceDto instance) =>
    <String, dynamic>{'id': ?instance.id, 'config': ?instance.config?.toJson()};

ModelCapabilitiesDto _$ModelCapabilitiesDtoFromJson(
  Map<String, dynamic> json,
) => ModelCapabilitiesDto(
  vision: json['vision'] as bool?,
  trainedForToolUse: json['trained_for_tool_use'] as bool?,
);

Map<String, dynamic> _$ModelCapabilitiesDtoToJson(
  ModelCapabilitiesDto instance,
) => <String, dynamic>{
  'vision': ?instance.vision,
  'trained_for_tool_use': ?instance.trainedForToolUse,
};

QuantizationDto _$QuantizationDtoFromJson(Map<String, dynamic> json) =>
    QuantizationDto(
      name: json['name'] as String?,
      bitsPerWeight: json['bits_per_weight'] as num?,
    );

Map<String, dynamic> _$QuantizationDtoToJson(QuantizationDto instance) =>
    <String, dynamic>{
      'name': ?instance.name,
      'bits_per_weight': ?instance.bitsPerWeight,
    };

LmStudioModelDto _$LmStudioModelDtoFromJson(
  Map<String, dynamic> json,
) => LmStudioModelDto(
  key: json['key'] as String,
  type: json['type'] as String,
  publisher: json['publisher'] as String?,
  displayName: json['display_name'] as String?,
  architecture: json['architecture'] as String?,
  quantization: json['quantization'] == null
      ? null
      : QuantizationDto.fromJson(json['quantization'] as Map<String, dynamic>),
  sizeBytes: (json['size_bytes'] as num?)?.toInt(),
  paramsString: json['params_string'] as String?,
  loadedInstances:
      (json['loaded_instances'] as List<dynamic>?)
          ?.map((e) => LoadedInstanceDto.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  maxContextLength: (json['max_context_length'] as num?)?.toInt(),
  format: json['format'] as String?,
  capabilities: json['capabilities'] == null
      ? null
      : ModelCapabilitiesDto.fromJson(
          json['capabilities'] as Map<String, dynamic>,
        ),
);

Map<String, dynamic> _$LmStudioModelDtoToJson(
  LmStudioModelDto instance,
) => <String, dynamic>{
  'key': instance.key,
  'type': instance.type,
  'publisher': ?instance.publisher,
  'display_name': ?instance.displayName,
  'architecture': ?instance.architecture,
  'quantization': ?instance.quantization?.toJson(),
  'size_bytes': ?instance.sizeBytes,
  'params_string': ?instance.paramsString,
  'loaded_instances': instance.loadedInstances.map((e) => e.toJson()).toList(),
  'max_context_length': ?instance.maxContextLength,
  'format': ?instance.format,
  'capabilities': ?instance.capabilities?.toJson(),
};

LoadModelRequestDto _$LoadModelRequestDtoFromJson(Map<String, dynamic> json) =>
    LoadModelRequestDto(
      model: json['model'] as String,
      contextLength: (json['context_length'] as num?)?.toInt(),
    );

Map<String, dynamic> _$LoadModelRequestDtoToJson(
  LoadModelRequestDto instance,
) => <String, dynamic>{
  'model': instance.model,
  'context_length': ?instance.contextLength,
};

LoadModelResponseDto _$LoadModelResponseDtoFromJson(
  Map<String, dynamic> json,
) => LoadModelResponseDto(
  type: json['type'] as String?,
  instanceId: json['instance_id'] as String?,
  loadTimeSeconds: json['load_time_seconds'] as num?,
  status: json['status'] as String?,
  loadConfig: json['load_config'] == null
      ? null
      : LoadConfigDto.fromJson(json['load_config'] as Map<String, dynamic>),
);

Map<String, dynamic> _$LoadModelResponseDtoToJson(
  LoadModelResponseDto instance,
) => <String, dynamic>{
  'type': ?instance.type,
  'instance_id': ?instance.instanceId,
  'load_time_seconds': ?instance.loadTimeSeconds,
  'status': ?instance.status,
  'load_config': ?instance.loadConfig?.toJson(),
};

UnloadModelRequestDto _$UnloadModelRequestDtoFromJson(
  Map<String, dynamic> json,
) => UnloadModelRequestDto(instanceId: json['instance_id'] as String);

Map<String, dynamic> _$UnloadModelRequestDtoToJson(
  UnloadModelRequestDto instance,
) => <String, dynamic>{'instance_id': instance.instanceId};

UnloadModelResponseDto _$UnloadModelResponseDtoFromJson(
  Map<String, dynamic> json,
) => UnloadModelResponseDto(instanceId: json['instance_id'] as String?);

Map<String, dynamic> _$UnloadModelResponseDtoToJson(
  UnloadModelResponseDto instance,
) => <String, dynamic>{'instance_id': ?instance.instanceId};
