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

Model _$ModelFromJson(Map<String, dynamic> json) => Model(
  name: json['name'] as String,
  key: json['key'] as String,
  modifiedAt: json['modifiedAt'] == null
      ? null
      : DateTime.parse(json['modifiedAt'] as String),
  size: (json['size'] as num).toInt(),
  digest: json['digest'] as String?,
  details: json['details'] == null
      ? null
      : ModelDetails.fromJson(json['details'] as Map<String, dynamic>),
);

Map<String, dynamic> _$ModelToJson(Model instance) =>
    <String, dynamic>{
      'name': instance.name,
      'key': instance.key,
      'modifiedAt': instance.modifiedAt?.toIso8601String(),
      'size': instance.size,
      'digest': instance.digest,
      'details': instance.details?.toJson(),
    };
