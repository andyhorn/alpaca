// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FunctionCallDto _$FunctionCallDtoFromJson(Map<String, dynamic> json) =>
    FunctionCallDto(name: json['name'] as String, arguments: json['arguments']);

Map<String, dynamic> _$FunctionCallDtoToJson(FunctionCallDto instance) =>
    <String, dynamic>{'name': instance.name, 'arguments': instance.arguments};

ToolCallDto _$ToolCallDtoFromJson(Map<String, dynamic> json) => ToolCallDto(
  id: json['id'] as String?,
  type: json['type'] as String?,
  function: FunctionCallDto.fromJson(json['function'] as Map<String, dynamic>),
);

Map<String, dynamic> _$ToolCallDtoToJson(ToolCallDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': instance.type,
      'function': instance.function.toJson(),
    };

ChatMessageDto _$ChatMessageDtoFromJson(Map<String, dynamic> json) =>
    ChatMessageDto(
      role: json['role'] as String,
      content: json['content'] as String?,
      thinking: json['thinking'] as String?,
      toolCalls: (json['tool_calls'] as List<dynamic>?)
          ?.map((e) => ToolCallDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      name: json['name'] as String?,
    );

Map<String, dynamic> _$ChatMessageDtoToJson(ChatMessageDto instance) =>
    <String, dynamic>{
      'role': instance.role,
      'content': instance.content,
      'thinking': instance.thinking,
      'tool_calls': instance.toolCalls?.map((e) => e.toJson()).toList(),
      'name': instance.name,
    };

ToolFunctionDto _$ToolFunctionDtoFromJson(Map<String, dynamic> json) =>
    ToolFunctionDto(
      name: json['name'] as String,
      description: json['description'] as String?,
      parameters: json['parameters'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$ToolFunctionDtoToJson(ToolFunctionDto instance) =>
    <String, dynamic>{
      'name': instance.name,
      'description': instance.description,
      'parameters': instance.parameters,
    };

ToolDto _$ToolDtoFromJson(Map<String, dynamic> json) => ToolDto(
  type: json['type'] as String? ?? 'function',
  function: ToolFunctionDto.fromJson(json['function'] as Map<String, dynamic>),
);

Map<String, dynamic> _$ToolDtoToJson(ToolDto instance) => <String, dynamic>{
  'type': instance.type,
  'function': instance.function.toJson(),
};

ChatRequestDto _$ChatRequestDtoFromJson(Map<String, dynamic> json) =>
    ChatRequestDto(
      model: json['model'] as String,
      messages: (json['messages'] as List<dynamic>)
          .map((e) => ChatMessageDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      stream: json['stream'] as bool? ?? true,
      tools: (json['tools'] as List<dynamic>?)
          ?.map((e) => ToolDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$ChatRequestDtoToJson(ChatRequestDto instance) =>
    <String, dynamic>{
      'model': instance.model,
      'messages': instance.messages.map((e) => e.toJson()).toList(),
      'stream': instance.stream,
      'tools': instance.tools?.map((e) => e.toJson()).toList(),
    };

ChatChunkDto _$ChatChunkDtoFromJson(Map<String, dynamic> json) => ChatChunkDto(
  model: json['model'] as String,
  message: json['message'] == null
      ? null
      : ChatMessageDto.fromJson(json['message'] as Map<String, dynamic>),
  done: json['done'] as bool,
  doneReason: json['done_reason'] as String?,
  promptEvalCount: (json['prompt_eval_count'] as num?)?.toInt(),
  evalCount: (json['eval_count'] as num?)?.toInt(),
);

Map<String, dynamic> _$ChatChunkDtoToJson(ChatChunkDto instance) =>
    <String, dynamic>{
      'model': instance.model,
      'message': instance.message?.toJson(),
      'done': instance.done,
      'done_reason': instance.doneReason,
      'prompt_eval_count': instance.promptEvalCount,
      'eval_count': instance.evalCount,
    };
