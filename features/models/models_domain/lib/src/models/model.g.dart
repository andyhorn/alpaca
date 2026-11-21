// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ModelDetails _$ModelDetailsFromJson(Map<String, dynamic> json) => ModelDetails(
  parentModel: json['parentModel'] as String?,
  format: json['format'] as String?,
  family: json['family'] as String?,
  families: (json['families'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  parameterSize: json['parameterSize'] as String?,
  quantizationLevel: json['quantizationLevel'] as String?,
);

Map<String, dynamic> _$ModelDetailsToJson(ModelDetails instance) =>
    <String, dynamic>{
      'parentModel': instance.parentModel,
      'format': instance.format,
      'family': instance.family,
      'families': instance.families,
      'parameterSize': instance.parameterSize,
      'quantizationLevel': instance.quantizationLevel,
    };

ModelInstance _$ModelInstanceFromJson(Map<String, dynamic> json) =>
    ModelInstance(
      id: json['id'] as String,
      contextLength: (json['contextLength'] as num?)?.toInt(),
    );

Map<String, dynamic> _$ModelInstanceToJson(ModelInstance instance) =>
    <String, dynamic>{
      'id': instance.id,
      'contextLength': instance.contextLength,
    };

OllamaModel _$OllamaModelFromJson(Map<String, dynamic> json) => OllamaModel(
  name: json['name'] as String,
  model: json['model'] as String,
  modifiedAt: json['modifiedAt'] == null
      ? null
      : DateTime.parse(json['modifiedAt'] as String),
  size: (json['size'] as num).toInt(),
  digest: json['digest'] as String?,
  details: json['details'] == null
      ? null
      : ModelDetails.fromJson(json['details'] as Map<String, dynamic>),
  displayName: json['displayName'] as String?,
  instances:
      (json['instances'] as List<dynamic>?)
          ?.map((e) => ModelInstance.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  maxContextLength: (json['maxContextLength'] as num?)?.toInt(),
);

Map<String, dynamic> _$OllamaModelToJson(OllamaModel instance) =>
    <String, dynamic>{
      'name': instance.name,
      'model': instance.model,
      'modifiedAt': instance.modifiedAt?.toIso8601String(),
      'size': instance.size,
      'digest': instance.digest,
      'details': instance.details?.toJson(),
      'displayName': instance.displayName,
      'instances': instance.instances.map((e) => e.toJson()).toList(),
      'maxContextLength': instance.maxContextLength,
    };
