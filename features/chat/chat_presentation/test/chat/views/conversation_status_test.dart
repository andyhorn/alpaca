import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/src/chat/views/conversation_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConversationStatus.fromMessages', () {
    test('is empty for no messages', () {
      final status = ConversationStatus.fromMessages(const []);

      expect(status.sentCount, 0);
      expect(status.replyCount, 0);
      expect(status.toolCallCounts, isEmpty);
      expect(status.failedToolResults, 0);
      expect(status.tokenTotals, isNull);
      expect(status.lastAssistantUsage, isNull);
      expect(status.updatedAt, isNull);
    });

    test('counts sent messages and replies by role', () {
      final status = ConversationStatus.fromMessages([
        Message(role: Role.system, content: 'Be brief'),
        Message(role: Role.user, content: 'One'),
        Message(role: Role.assistant, content: 'Reply'),
        Message(role: Role.user, content: 'Two'),
        Message(role: Role.assistant, content: 'Reply'),
        Message(role: Role.assistant, content: 'Another'),
      ]);

      expect(status.sentCount, 2);
      expect(status.replyCount, 3);
    });

    test('reports no token data when no message has usage', () {
      final status = ConversationStatus.fromMessages([
        Message(role: Role.user, content: 'Hi'),
        Message(role: Role.assistant, content: 'Hello'),
      ]);

      expect(status.tokenTotals, isNull);
      expect(status.lastAssistantUsage, isNull);
    });

    test('sums usage and treats a missing count as zero', () {
      final status = ConversationStatus.fromMessages([
        Message(
          role: Role.assistant,
          content: 'A',
          usage: const TokenUsage(promptTokens: 100, completionTokens: 10),
        ),
        Message(
          role: Role.assistant,
          content: 'B',
          usage: const TokenUsage(completionTokens: 5),
        ),
      ]);

      expect(status.tokenTotals, (prompt: 100, completion: 15));
      expect(status.lastAssistantUsage?.promptTokens, isNull);
      expect(status.lastAssistantUsage?.completionTokens, 5);
    });

    test('takes the last assistant usage even when tool messages follow', () {
      final status = ConversationStatus.fromMessages([
        Message(
          role: Role.assistant,
          content: '',
          usage: const TokenUsage(promptTokens: 10, completionTokens: 1),
        ),
        Message(role: Role.tool, content: 'ok'),
        Message(
          role: Role.assistant,
          content: 'Done',
          usage: const TokenUsage(promptTokens: 20, completionTokens: 2),
        ),
        Message(role: Role.tool, content: 'ok'),
      ]);

      expect(status.lastAssistantUsage?.promptTokens, 20);
      expect(status.tokenTotals, (prompt: 30, completion: 3));
    });

    test('totals count every request of a reply but Context uses the last', () {
      final status = ConversationStatus.fromMessages([
        Message(role: Role.user, content: 'Go'),
        Message(
          role: Role.assistant,
          content: 'Done',
          usage: const TokenUsage(promptTokens: 20, completionTokens: 2),
          totalUsage: const TokenUsage(promptTokens: 30, completionTokens: 3),
        ),
        Message(role: Role.user, content: 'Again'),
        Message(
          role: Role.assistant,
          content: 'Ok',
          usage: const TokenUsage(promptTokens: 5, completionTokens: 1),
        ),
      ]);

      expect(status.tokenTotals, (prompt: 35, completion: 4));
      expect(status.lastAssistantUsage?.promptTokens, 5);
    });

    test('uses totalUsage alone for the last reply Context', () {
      final status = ConversationStatus.fromMessages([
        Message(
          role: Role.assistant,
          content: 'Done',
          usage: const TokenUsage(promptTokens: 20, completionTokens: 2),
          totalUsage: const TokenUsage(promptTokens: 30, completionTokens: 3),
        ),
      ]);

      expect(status.lastAssistantUsage?.promptTokens, 20);
      expect(status.lastAssistantUsage?.completionTokens, 2);
      expect(status.tokenTotals, (prompt: 30, completion: 3));
    });

    test('has no last usage when only an earlier reply reported it', () {
      final status = ConversationStatus.fromMessages([
        Message(
          role: Role.assistant,
          content: 'First',
          usage: const TokenUsage(promptTokens: 10, completionTokens: 1),
        ),
        Message(role: Role.user, content: 'More'),
        Message(role: Role.assistant, content: 'Second'),
      ]);

      expect(status.lastAssistantUsage, isNull);
      expect(status.tokenTotals, (prompt: 10, completion: 1));
    });

    test('counts tool calls by name in first-seen order', () {
      final status = ConversationStatus.fromMessages([
        Message(
          role: Role.assistant,
          content: '',
          toolCalls: [
            ToolCall(name: 'web_fetch', arguments: '{}'),
            ToolCall(name: 'calc', arguments: '{}'),
            ToolCall(name: 'web_fetch', arguments: '{}'),
          ],
        ),
        Message(
          role: Role.assistant,
          content: '',
          toolCalls: [ToolCall(name: 'calc', arguments: '{}')],
        ),
      ]);

      expect(status.toolCallCounts, {'web_fetch': 2, 'calc': 2});
      expect(status.toolCallCounts.keys, ['web_fetch', 'calc']);
    });

    test('counts failed tool results', () {
      final status = ConversationStatus.fromMessages([
        Message(
          role: Role.tool,
          content: '',
          toolResults: [
            ToolResult(toolCallId: 'a', content: 'ok', success: true),
            ToolResult(toolCallId: 'b', content: 'boom', success: false),
          ],
        ),
        Message(
          role: Role.tool,
          content: '',
          toolResults: [
            ToolResult(toolCallId: 'c', content: 'boom', success: false),
          ],
        ),
      ]);

      expect(status.failedToolResults, 2);
      expect(status.toolCallCounts, isEmpty);
    });

    test('takes updatedAt from the last message', () {
      final status = ConversationStatus.fromMessages([
        Message(
          role: Role.user,
          content: 'Early',
          createdAt: DateTime.utc(2026, 1, 1),
        ),
        Message(
          role: Role.assistant,
          content: 'Late',
          createdAt: DateTime.utc(2026, 1, 2),
        ),
      ]);

      expect(status.updatedAt, DateTime.utc(2026, 1, 2));
    });

    test('toolCallCounts cannot be modified', () {
      final status = ConversationStatus.fromMessages(const []);

      expect(() => status.toolCallCounts['x'] = 1, throwsUnsupportedError);
    });
  });
}
