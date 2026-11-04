// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ModelDetailsDto _$ModelDetailsDtoFromJson(Map<String, dynamic> json) =>
    ModelDetailsDto(
      parentModel: json['parent_model'] as String?,
      format: json['format'] as String?,
      family: json['family'] as String?,
      families: (json['families'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      parameterSize: json['parameter_size'] as String?,
      quantizationLevel: json['quantization_level'] as String?,
    );

Map<String, dynamic> _$ModelDetailsDtoToJson(ModelDetailsDto instance) =>
    <String, dynamic>{
      'parent_model': instance.parentModel,
      'format': instance.format,
      'family': instance.family,
      'families': instance.families,
      'parameter_size': instance.parameterSize,
      'quantization_level': instance.quantizationLevel,
    };

OllamaModelDto _$OllamaModelDtoFromJson(Map<String, dynamic> json) =>
    OllamaModelDto(
      name: json['name'] as String,
      model: json['model'] as String,
      modifiedAt: const OllamaTimestampConverter().fromJson(
        json['modified_at'] as String,
      ),
      size: (json['size'] as num).toInt(),
      digest: json['digest'] as String,
      details: json['details'] == null
          ? null
          : ModelDetailsDto.fromJson(json['details'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$OllamaModelDtoToJson(
  OllamaModelDto instance,
) => <String, dynamic>{
  'name': instance.name,
  'model': instance.model,
  'modified_at': const OllamaTimestampConverter().toJson(instance.modifiedAt),
  'size': instance.size,
  'digest': instance.digest,
  'details': instance.details?.toJson(),
};
