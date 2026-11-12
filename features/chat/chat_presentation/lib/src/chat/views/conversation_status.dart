import 'package:chat_domain/chat_domain.dart';

/// What a transcript adds up to: message and tool call counts, token totals,
/// and the facts the status dialog reports about the last reply.
class ConversationStatus {
  const ConversationStatus._({
    required this.sentCount,
    required this.replyCount,
    required this.toolCallCounts,
    required this.failedToolResults,
    required this.tokenTotals,
    required this.lastAssistantUsage,
    required this.updatedAt,
  });

  /// Summarizes [messages] in a single pass.
  factory ConversationStatus.fromMessages(List<Message> messages) {
    var sent = 0;
    var replies = 0;
    var failed = 0;
    var reported = false;
    var prompt = 0;
    var completion = 0;
    TokenUsage? lastAssistantUsage;
    final toolCallCounts = <String, int>{};

    for (final message in messages) {
      switch (message.role) {
        case Role.user:
          sent++;
        case Role.assistant:
          replies++;
          lastAssistantUsage = message.usage;
        default:
          break;
      }
      for (final call in message.toolCalls ?? const <ToolCall>[]) {
        toolCallCounts[call.name] = (toolCallCounts[call.name] ?? 0) + 1;
      }
      for (final result in message.toolResults ?? const <ToolResult>[]) {
        if (!result.success) failed++;
      }
      if (message.totalUsage ?? message.usage case final usage?) {
        reported = true;
        prompt += usage.promptTokens ?? 0;
        completion += usage.completionTokens ?? 0;
      }
    }

    return ConversationStatus._(
      sentCount: sent,
      replyCount: replies,
      toolCallCounts: Map.unmodifiable(toolCallCounts),
      failedToolResults: failed,
      tokenTotals: reported ? (prompt: prompt, completion: completion) : null,
      lastAssistantUsage: lastAssistantUsage,
      updatedAt: messages.isEmpty ? null : messages.last.createdAt,
    );
  }

  /// Messages the user sent.
  final int sentCount;

  /// Messages the assistant replied with.
  final int replyCount;

  /// Tool calls issued, counted by tool name in the order first seen.
  final Map<String, int> toolCallCounts;

  /// Tool results that reported failure.
  final int failedToolResults;

  /// Prompt and completion tokens summed over every message that reports
  /// usage, counting every request of a tool-calling reply; null when none
  /// does.
  final ({int prompt, int completion})? tokenTotals;

  /// The usage reported on the last assistant message; null when there is no
  /// assistant message or it reports none.
  final TokenUsage? lastAssistantUsage;

  /// When the last message was created; null for an empty transcript.
  final DateTime? updatedAt;
}
