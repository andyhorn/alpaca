// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ollama_api.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatCompletionRequest _$ChatCompletionRequestFromJson(
  Map<String, dynamic> json,
) => ChatCompletionRequest(
  model: json['model'] as String,
  messages: (json['messages'] as List<dynamic>)
      .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
      .toList(),
  stream: json['stream'] as bool? ?? true,
);

Map<String, dynamic> _$ChatCompletionRequestToJson(
  ChatCompletionRequest instance,
) => <String, dynamic>{
  'model': instance.model,
  'messages': instance.messages.map((e) => e.toJson()).toList(),
  'stream': instance.stream,
};

ChatMessage _$ChatMessageFromJson(Map<String, dynamic> json) => ChatMessage(
  role: json['role'] as String,
  content: json['content'] as String,
  toolCalls: (json['toolCalls'] as List<dynamic>?)
      ?.map((e) => ToolCallDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  name: json['name'] as String?,
);

Map<String, dynamic> _$ChatMessageToJson(ChatMessage instance) =>
    <String, dynamic>{
      'role': instance.role,
      'content': instance.content,
      'toolCalls': instance.toolCalls?.map((e) => e.toJson()).toList(),
      'name': instance.name,
    };

ToolCallDto _$ToolCallDtoFromJson(Map<String, dynamic> json) => ToolCallDto(
  id: json['id'] as String,
  type: json['type'] as String,
  function: FunctionCall.fromJson(json['function'] as Map<String, dynamic>),
);

Map<String, dynamic> _$ToolCallDtoToJson(ToolCallDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': instance.type,
      'function': instance.function.toJson(),
    };

FunctionCall _$FunctionCallFromJson(Map<String, dynamic> json) => FunctionCall(
  name: json['name'] as String,
  arguments: json['arguments'] as String,
);

Map<String, dynamic> _$FunctionCallToJson(FunctionCall instance) =>
    <String, dynamic>{'name': instance.name, 'arguments': instance.arguments};

ToolResultDto _$ToolResultDtoFromJson(Map<String, dynamic> json) =>
    ToolResultDto(
      toolCallId: json['toolCallId'] as String,
      content: json['content'] as String,
    );

Map<String, dynamic> _$ToolResultDtoToJson(ToolResultDto instance) =>
    <String, dynamic>{
      'toolCallId': instance.toolCallId,
      'content': instance.content,
    };

ChatCompletionResponse _$ChatCompletionResponseFromJson(
  Map<String, dynamic> json,
) => ChatCompletionResponse(
  id: json['id'] as String,
  model: json['model'] as String,
  choices: (json['choices'] as List<dynamic>)
      .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
      .toList(),
  done: json['done'] as bool,
);

Map<String, dynamic> _$ChatCompletionResponseToJson(
  ChatCompletionResponse instance,
) => <String, dynamic>{
  'id': instance.id,
  'model': instance.model,
  'choices': instance.choices.map((e) => e.toJson()).toList(),
  'done': instance.done,
};

ModelsResponse _$ModelsResponseFromJson(Map<String, dynamic> json) =>
    ModelsResponse(
      models: (json['models'] as List<dynamic>)
          .map((e) => OllamaModelDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$ModelsResponseToJson(ModelsResponse instance) =>
    <String, dynamic>{
      'models': instance.models.map((e) => e.toJson()).toList(),
    };

OllamaModelDto _$OllamaModelDtoFromJson(Map<String, dynamic> json) =>
    OllamaModelDto(
      name: json['name'] as String,
      model: json['model'] as String,
      modifiedAt: DateTime.parse(json['modifiedAt'] as String),
      size: (json['size'] as num).toInt(),
      digest: json['digest'] as String,
      details: json['details'] == null
          ? null
          : ModelDetailsDto.fromJson(json['details'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$OllamaModelDtoToJson(OllamaModelDto instance) =>
    <String, dynamic>{
      'name': instance.name,
      'model': instance.model,
      'modifiedAt': instance.modifiedAt.toIso8601String(),
      'size': instance.size,
      'digest': instance.digest,
      'details': instance.details?.toJson(),
    };

ModelDetailsDto _$ModelDetailsDtoFromJson(Map<String, dynamic> json) =>
    ModelDetailsDto(
      parentModel: json['parentModel'] as String?,
      format: json['format'] as String?,
      family: json['family'] as String?,
      families: (json['families'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      parameterSize: json['parameterSize'] as String?,
      quantizationLevel: json['quantizationLevel'] as String?,
    );

Map<String, dynamic> _$ModelDetailsDtoToJson(ModelDetailsDto instance) =>
    <String, dynamic>{
      'parentModel': instance.parentModel,
      'format': instance.format,
      'family': instance.family,
      'families': instance.families,
      'parameterSize': instance.parameterSize,
      'quantizationLevel': instance.quantizationLevel,
    };
