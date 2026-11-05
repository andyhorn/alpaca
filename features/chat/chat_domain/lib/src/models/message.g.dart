// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolCall _$ToolCallFromJson(Map<String, dynamic> json) => ToolCall(
  id: json['id'] as String?,
  name: json['name'] as String,
  arguments: json['arguments'] as String,
);

Map<String, dynamic> _$ToolCallToJson(ToolCall instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'arguments': instance.arguments,
};

ToolResult _$ToolResultFromJson(Map<String, dynamic> json) => ToolResult(
  toolCallId: json['toolCallId'] as String,
  content: json['content'] as String,
  success: json['success'] as bool? ?? true,
);

Map<String, dynamic> _$ToolResultToJson(ToolResult instance) =>
    <String, dynamic>{
      'toolCallId': instance.toolCallId,
      'content': instance.content,
      'success': instance.success,
    };

Message _$MessageFromJson(Map<String, dynamic> json) => Message(
  id: json['id'] as String?,
  role: $enumDecode(_$RoleEnumMap, json['role']),
  content: json['content'] as String,
  createdAt: json['createdAt'] == null
      ? null
      : DateTime.parse(json['createdAt'] as String),
  toolCalls: (json['toolCalls'] as List<dynamic>?)
      ?.map((e) => ToolCall.fromJson(e as Map<String, dynamic>))
      .toList(),
  toolResults: (json['toolResults'] as List<dynamic>?)
      ?.map((e) => ToolResult.fromJson(e as Map<String, dynamic>))
      .toList(),
  thinking: json['thinking'] as String?,
);

Map<String, dynamic> _$MessageToJson(Message instance) => <String, dynamic>{
  'id': instance.id,
  'role': _$RoleEnumMap[instance.role]!,
  'content': instance.content,
  'createdAt': instance.createdAt.toIso8601String(),
  'toolCalls': instance.toolCalls?.map((e) => e.toJson()).toList(),
  'toolResults': instance.toolResults?.map((e) => e.toJson()).toList(),
  'thinking': instance.thinking,
};

const _$RoleEnumMap = {
  Role.user: 'user',
  Role.assistant: 'assistant',
  Role.system: 'system',
  Role.tool: 'tool',
};
