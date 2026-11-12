// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolCallFunctionDto _$ToolCallFunctionDtoFromJson(Map<String, dynamic> json) =>
    ToolCallFunctionDto(
      name: json['name'] as String,
      arguments: json['arguments'] as String? ?? '',
    );

Map<String, dynamic> _$ToolCallFunctionDtoToJson(
  ToolCallFunctionDto instance,
) => <String, dynamic>{'name': instance.name, 'arguments': instance.arguments};

ToolCallDto _$ToolCallDtoFromJson(Map<String, dynamic> json) => ToolCallDto(
  id: json['id'] as String?,
  type: json['type'] as String? ?? 'function',
  function: ToolCallFunctionDto.fromJson(
    json['function'] as Map<String, dynamic>,
  ),
);

Map<String, dynamic> _$ToolCallDtoToJson(ToolCallDto instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'type': instance.type,
      'function': instance.function.toJson(),
    };

ChatMessageDto _$ChatMessageDtoFromJson(Map<String, dynamic> json) =>
    ChatMessageDto(
      role: json['role'] as String,
      content: json['content'] as String?,
      toolCalls: (json['tool_calls'] as List<dynamic>?)
          ?.map((e) => ToolCallDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      toolCallId: json['tool_call_id'] as String?,
    );

Map<String, dynamic> _$ChatMessageDtoToJson(ChatMessageDto instance) =>
    <String, dynamic>{
      'role': instance.role,
      'content': instance.content,
      'tool_calls': ?instance.toolCalls?.map((e) => e.toJson()).toList(),
      'tool_call_id': ?instance.toolCallId,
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
      'description': ?instance.description,
      'parameters': ?instance.parameters,
    };

ToolDto _$ToolDtoFromJson(Map<String, dynamic> json) => ToolDto(
  type: json['type'] as String? ?? 'function',
  function: ToolFunctionDto.fromJson(json['function'] as Map<String, dynamic>),
);

Map<String, dynamic> _$ToolDtoToJson(ToolDto instance) => <String, dynamic>{
  'type': instance.type,
  'function': instance.function.toJson(),
};

StreamOptionsDto _$StreamOptionsDtoFromJson(Map<String, dynamic> json) =>
    StreamOptionsDto(includeUsage: json['include_usage'] as bool? ?? true);

Map<String, dynamic> _$StreamOptionsDtoToJson(StreamOptionsDto instance) =>
    <String, dynamic>{'include_usage': instance.includeUsage};

ChatRequestDto _$ChatRequestDtoFromJson(Map<String, dynamic> json) =>
    ChatRequestDto(
      model: json['model'] as String,
      messages: (json['messages'] as List<dynamic>)
          .map((e) => ChatMessageDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      stream: json['stream'] as bool? ?? true,
      streamOptions: json['stream_options'] == null
          ? null
          : StreamOptionsDto.fromJson(
              json['stream_options'] as Map<String, dynamic>,
            ),
      tools: (json['tools'] as List<dynamic>?)
          ?.map((e) => ToolDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$ChatRequestDtoToJson(ChatRequestDto instance) =>
    <String, dynamic>{
      'model': instance.model,
      'messages': instance.messages.map((e) => e.toJson()).toList(),
      'stream': instance.stream,
      'stream_options': ?instance.streamOptions?.toJson(),
      'tools': ?instance.tools?.map((e) => e.toJson()).toList(),
    };

UsageDto _$UsageDtoFromJson(Map<String, dynamic> json) => UsageDto(
  promptTokens: (json['prompt_tokens'] as num?)?.toInt(),
  completionTokens: (json['completion_tokens'] as num?)?.toInt(),
);

Map<String, dynamic> _$UsageDtoToJson(UsageDto instance) => <String, dynamic>{
  'prompt_tokens': instance.promptTokens,
  'completion_tokens': instance.completionTokens,
};
