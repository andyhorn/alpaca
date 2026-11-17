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

TokenUsage _$TokenUsageFromJson(Map<String, dynamic> json) => TokenUsage(
  promptTokens: (json['promptTokens'] as num?)?.toInt(),
  completionTokens: (json['completionTokens'] as num?)?.toInt(),
);

Map<String, dynamic> _$TokenUsageToJson(TokenUsage instance) =>
    <String, dynamic>{
      'promptTokens': instance.promptTokens,
      'completionTokens': instance.completionTokens,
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
  usage: json['usage'] == null
      ? null
      : TokenUsage.fromJson(json['usage'] as Map<String, dynamic>),
  totalUsage: json['totalUsage'] == null
      ? null
      : TokenUsage.fromJson(json['totalUsage'] as Map<String, dynamic>),
  stopped: json['stopped'] as bool? ?? false,
);

Map<String, dynamic> _$MessageToJson(Message instance) => <String, dynamic>{
  'id': instance.id,
  'role': _$RoleEnumMap[instance.role]!,
  'content': instance.content,
  'createdAt': instance.createdAt.toIso8601String(),
  'toolCalls': instance.toolCalls?.map((e) => e.toJson()).toList(),
  'toolResults': instance.toolResults?.map((e) => e.toJson()).toList(),
  'thinking': instance.thinking,
  'usage': instance.usage?.toJson(),
  'totalUsage': instance.totalUsage?.toJson(),
  'stopped': instance.stopped,
};

const _$RoleEnumMap = {
  Role.user: 'user',
  Role.assistant: 'assistant',
  Role.system: 'system',
  Role.tool: 'tool',
};
