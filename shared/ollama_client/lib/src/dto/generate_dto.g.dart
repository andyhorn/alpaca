// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'generate_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GenerateRequestDto _$GenerateRequestDtoFromJson(Map<String, dynamic> json) =>
    GenerateRequestDto(
      model: json['model'] as String,
      prompt: json['prompt'] as String,
      images: (json['images'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      stream: json['stream'] as bool? ?? true,
    );

Map<String, dynamic> _$GenerateRequestDtoToJson(GenerateRequestDto instance) =>
    <String, dynamic>{
      'model': instance.model,
      'prompt': instance.prompt,
      'images': instance.images,
      'stream': instance.stream,
    };

GenerateChunkDto _$GenerateChunkDtoFromJson(Map<String, dynamic> json) =>
    GenerateChunkDto(
      model: json['model'] as String,
      response: json['response'] as String,
      done: json['done'] as bool,
      doneReason: json['done_reason'] as String?,
    );

Map<String, dynamic> _$GenerateChunkDtoToJson(GenerateChunkDto instance) =>
    <String, dynamic>{
      'model': instance.model,
      'response': instance.response,
      'done': instance.done,
      'done_reason': instance.doneReason,
    };
