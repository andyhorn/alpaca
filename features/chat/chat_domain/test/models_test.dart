// Test file for chat_domain models

import 'package:chat_domain/chat_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Message', () {
    test('creates a message with default values', () {
      final message = Message(
        role: Role.user,
        content: 'Hello',
      );

      expect(message.id, isNotEmpty);
      expect(message.role, equals(Role.user));
      expect(message.content, equals('Hello'));
      expect(message.createdAt, isNotNull);
      expect(message.toolCalls, isNull);
      expect(message.toolResults, isNull);
    });

    test('creates a message with tool calls', () {
      final toolCall = ToolCall(
        id: 'tool_1',
        name: 'web_fetch',
        arguments: '{"url": "https://example.com"}',
      );

      final message = Message(
        role: Role.assistant,
        content: 'I found something',
        toolCalls: [toolCall],
      );

      expect(message.toolCalls, hasLength(1));
      expect(message.toolCalls!.first.id, equals('tool_1'));
    });

    test('copyWith updates fields correctly', () {
      final message = Message(
        role: Role.user,
        content: 'Hello',
      );

      final updated = message.copyWith(content: 'Updated');

      expect(updated.content, equals('Updated'));
      expect(updated.role, equals(Role.user));
    });
  });

  group('ChatSession', () {
    test('creates a session with default values', () {
      final session = ChatSession(
        id: 'session_1',
        model: 'llama3',
        title: 'Test Chat',
        messages: [],
        createdAt: DateTime.now(),
      );

      expect(session.id, equals('session_1'));
      expect(session.model, equals('llama3'));
      expect(session.title, equals('Test Chat'));
      expect(session.messages, isEmpty);
      expect(session.status, equals(ChatStatus.active));
    });

    test('addMessage adds a message to the session', () {
      final session = ChatSession(
        id: 'session_1',
        model: 'llama3',
        title: 'Test Chat',
        messages: [],
        createdAt: DateTime.now(),
      );

      final message = Message(
        role: Role.user,
        content: 'Hello',
      );

      final updated = session.addMessage(message);

      expect(updated.messages, hasLength(1));
      expect(updated.messages.first, equals(message));
      expect(updated.updatedAt, isNotNull);
    });

    test('archive changes status to archived', () {
      final session = ChatSession(
        id: 'session_1',
        model: 'llama3',
        title: 'Test Chat',
        messages: [],
        createdAt: DateTime.now(),
      );

      final archived = session.archive();

      expect(archived.status, equals(ChatStatus.archived));
    });
  });

  group('ToolResult', () {
    test('creates success result', () {
      final result = ToolResult.ok('tool_1', 'Success');

      expect(result.toolCallId, equals('tool_1'));
      expect(result.content, equals('Success'));
      expect(result.success, isTrue);
    });

    test('creates error result', () {
      final result = ToolResult.error('tool_1', 'Failed');

      expect(result.toolCallId, equals('tool_1'));
      expect(result.content, equals('Failed'));
      expect(result.success, isFalse);
    });

    test('copyWith updates fields correctly', () {
      final result = ToolResult.ok('tool_1', 'Original');

      final updated = result.copyWith(content: 'Updated');

      expect(updated.content, equals('Updated'));
      expect(updated.success, isTrue);
    });

    test('copyWith can update success field', () {
      final result = ToolResult.ok('tool_1', 'Success');

      final updated = result.copyWith(success: false);

      expect(updated.success, isFalse);
    });
  });
}
