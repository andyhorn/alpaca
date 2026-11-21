import 'package:clock/clock.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:patch/patch.dart';
import 'package:uuid/uuid.dart';

part 'message.g.dart';

enum Role {
  user('user'),
  assistant('assistant'),
  system('system'),
  tool('tool');

  const Role(this.value);
  final String value;
}

@JsonSerializable()
class ToolCall {
  final String id;
  final String name;
  final String arguments;

  ToolCall({
    String? id,
    required this.name,
    required this.arguments,
  }) : id = id ?? const Uuid().v4();

  factory ToolCall.fromJson(Map<String, dynamic> json) => _$ToolCallFromJson(json);
  Map<String, dynamic> toJson() => _$ToolCallToJson(this);

  ToolCall copyWith({
    Patch<String> id = const Unchanged(),
    String? name,
    String? arguments,
  }) {
    return ToolCall(
      id: id.resolve(this.id),
      name: name ?? this.name,
      arguments: arguments ?? this.arguments,
    );
  }
}

@JsonSerializable()
class ToolResult {
  final String toolCallId;
  final String content;
  final bool success;

  const ToolResult({
    required this.toolCallId,
    required this.content,
    this.success = true,
  });

  factory ToolResult.fromJson(Map<String, dynamic> json) => _$ToolResultFromJson(json);
  Map<String, dynamic> toJson() => _$ToolResultToJson(this);

  ToolResult copyWith({
    String? toolCallId,
    String? content,
    bool? success,
  }) {
    return ToolResult(
      toolCallId: toolCallId ?? this.toolCallId,
      content: content ?? this.content,
      success: success ?? this.success,
    );
  }

  static ToolResult ok(String toolCallId, String content) => ToolResult(
        toolCallId: toolCallId,
        content: content,
      );

  static ToolResult error(String toolCallId, String error) => ToolResult(
        toolCallId: toolCallId,
        content: error,
        success: false,
      );
}

/// Token counts a server reported for one request. Either count is null when
/// the server left it out.
@JsonSerializable()
class TokenUsage {
  /// Tokens in the prompt the server processed; null when not reported.
  final int? promptTokens;

  /// Tokens the model generated; null when not reported.
  final int? completionTokens;

  const TokenUsage({this.promptTokens, this.completionTokens});

  factory TokenUsage.fromJson(Map<String, dynamic> json) =>
      _$TokenUsageFromJson(json);
  Map<String, dynamic> toJson() => _$TokenUsageToJson(this);
}

@JsonSerializable()
class Message {
  final String id;
  final Role role;
  final String content;
  final DateTime createdAt;
  final List<ToolCall>? toolCalls;
  final List<ToolResult>? toolResults;

  /// The model's reasoning trace, streamed by thinking-capable models before
  /// (or instead of) [content]. Display-only: it is never replayed to the
  /// server in [ChatRepository.sendMessage] history.
  final String? thinking;

  /// The tokens the server reported for the request that produced this
  /// message; set on assistant messages only, and only when the server
  /// reports them.
  final TokenUsage? usage;

  /// The tokens summed over every request made for this reply, when a tool
  /// loop made more than one. Null when there was a single request (then
  /// [usage] is the total) or when no request reported usage.
  final TokenUsage? totalUsage;

  /// Whether the user stopped this reply before it finished, so the text is
  /// cut short. Display-only: it is never sent to the server.
  @JsonKey(defaultValue: false)
  final bool stopped;

  Message({
    String? id,
    required this.role,
    required this.content,
    DateTime? createdAt,
    this.toolCalls,
    this.toolResults,
    this.thinking,
    this.usage,
    this.totalUsage,
    this.stopped = false,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? clock.now();

  factory Message.fromJson(Map<String, dynamic> json) => _$MessageFromJson(json);
  Map<String, dynamic> toJson() => _$MessageToJson(this);

  Message copyWith({
    Patch<String> id = const Unchanged(),
    Role? role,
    String? content,
    Patch<DateTime> createdAt = const Unchanged(),
    Patch<List<ToolCall>?> toolCalls = const Unchanged(),
    Patch<List<ToolResult>?> toolResults = const Unchanged(),
    Patch<String?> thinking = const Unchanged(),
    Patch<TokenUsage?> usage = const Unchanged(),
    Patch<TokenUsage?> totalUsage = const Unchanged(),
    bool? stopped,
  }) {
    return Message(
      id: id.resolve(this.id),
      role: role ?? this.role,
      content: content ?? this.content,
      createdAt: createdAt.resolve(this.createdAt),
      toolCalls: toolCalls.resolve(this.toolCalls),
      toolResults: toolResults.resolve(this.toolResults),
      thinking: thinking.resolve(this.thinking),
      usage: usage.resolve(this.usage),
      totalUsage: totalUsage.resolve(this.totalUsage),
      stopped: stopped ?? this.stopped,
    );
  }
}
