// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'running_model_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RunningModelDto _$RunningModelDtoFromJson(Map<String, dynamic> json) =>
    RunningModelDto(
      name: json['name'] as String,
      model: json['model'] as String,
      contextLength: (json['context_length'] as num?)?.toInt(),
    );

Map<String, dynamic> _$RunningModelDtoToJson(RunningModelDto instance) =>
    <String, dynamic>{
      'name': instance.name,
      'model': instance.model,
      'context_length': instance.contextLength,
    };
