// Test file for chat_domain models

import 'dart:convert';

import 'package:chat_domain/chat_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patch/patch.dart';

void main() {
  group('Message', () {
    test('creates a message with default values', () {
      final message = Message(role: Role.user, content: 'Hello');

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
      final message = Message(role: Role.user, content: 'Hello');

      final updated = message.copyWith(content: 'Updated');

      expect(updated.content, equals('Updated'));
      expect(updated.role, equals(Role.user));
      expect(updated.id, equals(message.id));
    });

    test('copyWith can set nullable lists to null', () {
      final toolCall = ToolCall(name: 'fetch', arguments: '{}');
      final message = Message(
        role: Role.assistant,
        content: 'Result',
        toolCalls: [toolCall],
      );

      final updated = message.copyWith(toolCalls: const Value(null));

      expect(updated.toolCalls, isNull);
    });

    test('serializes to and from JSON', () {
      final createdAt = DateTime.utc(2026, 1, 2, 3, 4, 5);
      final message = Message(
        id: 'msg-1',
        role: Role.system,
        content: 'System prompt',
        createdAt: createdAt,
      );

      final json = message.toJson();
      final restored = Message.fromJson(json);

      expect(restored.id, equals(message.id));
      expect(restored.role, equals(message.role));
      expect(restored.content, equals(message.content));
      expect(restored.createdAt, equals(message.createdAt));
    });

    test('serializes tool calls and tool results', () {
      final message = Message(
        id: 'msg-2',
        role: Role.assistant,
        content: 'Using tool',
        toolCalls: [
          ToolCall(id: 'tc-1', name: 'search', arguments: '{"q":"x"}'),
        ],
        toolResults: [ToolResult.ok('tc-1', 'found')],
      );

      final json = message.toJson();
      final restored = Message.fromJson(json);

      expect(restored.toolCalls, hasLength(1));
      expect(restored.toolResults, hasLength(1));
      expect(restored.toolResults!.first.success, isTrue);
    });
  });

  group('Message usage', () {
    test('defaults to no usage', () {
      expect(Message(role: Role.assistant, content: 'Hi').usage, isNull);
    });

    test('round-trips through JSON with usage', () {
      final message = Message(
        id: 'msg-3',
        role: Role.assistant,
        content: 'Hi',
        usage: const TokenUsage(promptTokens: 10, completionTokens: 20),
      );

      final restored = Message.fromJson(
        jsonDecode(jsonEncode(message.toJson())) as Map<String, dynamic>,
      );

      expect(restored.usage?.promptTokens, equals(10));
      expect(restored.usage?.completionTokens, equals(20));
    });

    test('round-trips through JSON without usage', () {
      final message = Message(id: 'msg-4', role: Role.assistant, content: 'Hi');

      final restored = Message.fromJson(
        jsonDecode(jsonEncode(message.toJson())) as Map<String, dynamic>,
      );

      expect(restored.usage, isNull);
    });

    test('keeps a usage with only one count', () {
      final message = Message(
        role: Role.assistant,
        content: 'Hi',
        usage: const TokenUsage(completionTokens: 7),
      );

      final restored = Message.fromJson(message.toJson());

      expect(restored.usage?.promptTokens, isNull);
      expect(restored.usage?.completionTokens, equals(7));
    });

    test('loads legacy JSON that has no usage key', () {
      final legacy = <String, dynamic>{
        'id': 'old-1',
        'role': 'assistant',
        'content': 'Stored before usage existed',
        'createdAt': '2026-01-02T03:04:05.000Z',
        'toolCalls': null,
        'toolResults': null,
        'thinking': null,
      };

      final message = Message.fromJson(legacy);

      expect(message.content, equals('Stored before usage existed'));
      expect(message.usage, isNull);
      expect(message.totalUsage, isNull);
    });

    test('stopped defaults to false and survives JSON and copyWith', () {
      final message = Message(role: Role.assistant, content: 'Cut');

      expect(message.stopped, isFalse);
      final stopped = message.copyWith(stopped: true);
      expect(stopped.stopped, isTrue);
      expect(Message.fromJson(stopped.toJson()).stopped, isTrue);
      expect(stopped.copyWith(content: 'More').stopped, isTrue);
    });

    test('loads legacy JSON that has no stopped key', () {
      final legacy = <String, dynamic>{
        'id': 'old-1',
        'role': 'assistant',
        'content': 'Stored before stopped existed',
        'createdAt': '2026-01-02T03:04:05.000Z',
      };

      expect(Message.fromJson(legacy).stopped, isFalse);
    });

    test('round-trips totalUsage through JSON', () {
      final message = Message(
        role: Role.assistant,
        content: 'Hi',
        usage: const TokenUsage(promptTokens: 10, completionTokens: 20),
        totalUsage: const TokenUsage(promptTokens: 30, completionTokens: 45),
      );

      final restored = Message.fromJson(
        jsonDecode(jsonEncode(message.toJson())) as Map<String, dynamic>,
      );

      expect(restored.usage?.promptTokens, equals(10));
      expect(restored.totalUsage?.promptTokens, equals(30));
      expect(restored.totalUsage?.completionTokens, equals(45));
    });

    test('copyWith sets and clears totalUsage', () {
      final message = Message(role: Role.assistant, content: 'Hi');

      final withTotal = message.copyWith(
        totalUsage: const Value(TokenUsage(promptTokens: 3)),
      );
      final cleared = withTotal.copyWith(totalUsage: const Value(null));
      final untouched = withTotal.copyWith(content: 'Changed');

      expect(withTotal.totalUsage?.promptTokens, equals(3));
      expect(cleared.totalUsage, isNull);
      expect(untouched.totalUsage?.promptTokens, equals(3));
    });

    test('copyWith sets and clears usage', () {
      final message = Message(role: Role.assistant, content: 'Hi');

      final withUsage = message.copyWith(
        usage: const Value(TokenUsage(promptTokens: 1, completionTokens: 2)),
      );
      final cleared = withUsage.copyWith(usage: const Value(null));
      final untouched = withUsage.copyWith(content: 'Changed');

      expect(withUsage.usage?.promptTokens, equals(1));
      expect(cleared.usage, isNull);
      expect(untouched.usage?.completionTokens, equals(2));
    });
  });

  group('ToolCall', () {
    test('generates an id when not provided', () {
      final toolCall = ToolCall(name: 'name', arguments: '{}');

      expect(toolCall.id, isNotEmpty);
    });

    test('serializes to and from JSON', () {
      final toolCall = ToolCall(
        id: 'tc-1',
        name: 'weather',
        arguments: '{"city":"London"}',
      );

      final restored = ToolCall.fromJson(toolCall.toJson());

      expect(restored.id, equals(toolCall.id));
      expect(restored.name, equals(toolCall.name));
      expect(restored.arguments, equals(toolCall.arguments));
    });

    test('copyWith updates id via patch', () {
      final toolCall = ToolCall(id: 'old', name: 'n', arguments: '{}');

      final updated = toolCall.copyWith(id: const Value('new'));

      expect(updated.id, equals('new'));
      expect(updated.name, equals(toolCall.name));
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

    test('serializes to and from JSON', () {
      final result = ToolResult.error('tr-1', 'Oops');

      final restored = ToolResult.fromJson(result.toJson());

      expect(restored.toolCallId, equals(result.toolCallId));
      expect(restored.content, equals(result.content));
      expect(restored.success, isFalse);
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
      expect(session.serverUrl, isNull);
    });

    test('addMessage adds a message to the session', () {
      final session = ChatSession(
        id: 'session_1',
        model: 'llama3',
        title: 'Test Chat',
        messages: [],
        createdAt: DateTime.now(),
      );

      final message = Message(role: Role.user, content: 'Hello');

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

    test('summary returns first message content or default', () {
      final empty = ChatSession(
        id: 's1',
        model: 'm',
        title: 'T',
        messages: [],
        createdAt: DateTime.now(),
      );

      final withMessage = empty.addMessage(
        Message(role: Role.user, content: 'First line'),
      );

      expect(empty.summary, equals('New chat'));
      expect(withMessage.summary, equals('First line'));
    });

    test('copyWith can set updatedAt to null', () {
      final session = ChatSession(
        id: 's1',
        model: 'm',
        title: 'T',
        messages: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final updated = session.copyWith(updatedAt: const Value(null));

      expect(updated.updatedAt, isNull);
    });

    test('copyWith can set serverUrl via patch', () {
      final session = ChatSession(
        id: 's1',
        model: 'm',
        title: 'T',
        messages: [],
        createdAt: DateTime.now(),
      );

      final updated = session.copyWith(
        serverUrl: const Value('http://localhost'),
      );

      expect(updated.serverUrl, equals('http://localhost'));
    });

    test('copyWith can clear serverUrl via patch', () {
      final session = ChatSession(
        id: 's1',
        model: 'm',
        title: 'T',
        messages: [],
        createdAt: DateTime.now(),
        serverUrl: 'http://localhost',
      );

      final updated = session.copyWith(serverUrl: const Value(null));

      expect(updated.serverUrl, isNull);
    });

    test('serializes to and from JSON', () {
      final createdAt = DateTime.utc(2026, 2, 3);
      final session = ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Title',
        messages: [
          Message(
            id: 'm1',
            role: Role.user,
            content: 'Hi',
            createdAt: createdAt,
          ),
        ],
        createdAt: createdAt,
        status: ChatStatus.archived,
      );

      final json = session.toJson();
      final restored = ChatSession.fromJson(json);

      expect(restored.id, equals(session.id));
      expect(restored.status, equals(session.status));
      expect(restored.messages, hasLength(1));
      expect(restored.messages.first.content, equals('Hi'));
    });

    test('serializes serverUrl to and from JSON', () {
      final session = ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Title',
        messages: [],
        createdAt: DateTime.now(),
        serverUrl: 'http://localhost:11434',
      );

      final restored = ChatSession.fromJson(session.toJson());

      expect(restored.serverUrl, equals('http://localhost:11434'));
    });

    test('restores a session without serverUrl as null', () {
      final session = ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Title',
        messages: [],
        createdAt: DateTime.now(),
      );

      final restored = ChatSession.fromJson(session.toJson());

      expect(restored.serverUrl, isNull);
    });
  });

  group('OllamaModel', () {
    test('serializes to and from JSON with details', () {
      final modifiedAt = DateTime.utc(2026, 3, 4);
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: modifiedAt,
        size: 1234,
        digest: 'abc',
        details: const ModelDetails(family: 'llama', parameterSize: '8B'),
      );

      final restored = OllamaModel.fromJson(model.toJson());

      expect(restored.name, equals(model.name));
      expect(restored.details?.family, equals('llama'));
      expect(restored.details?.parameterSize, equals('8B'));
    });

    test('serializes without details', () {
      final model = OllamaModel(
        name: 'mistral',
        model: 'mistral:latest',
        modifiedAt: DateTime.utc(2026, 3, 5),
        size: 5678,
        digest: 'def',
      );

      final restored = OllamaModel.fromJson(model.toJson());

      expect(restored.details, isNull);
      expect(restored.size, equals(5678));
    });

    test('copyWith leaves modifiedAt and digest unchanged by default', () {
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2026, 3, 4),
        size: 1234,
        digest: 'abc',
      );

      final updated = model.copyWith(size: 9999);

      expect(updated.modifiedAt, equals(model.modifiedAt));
      expect(updated.digest, equals('abc'));
    });

    test('copyWith can replace and clear modifiedAt and digest', () {
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2026, 3, 4),
        size: 1234,
        digest: 'abc',
      );
      final replacement = DateTime.utc(2026, 3, 5);

      final replaced = model.copyWith(
        modifiedAt: Value(replacement),
        digest: const Value('def'),
      );
      final cleared = model.copyWith(
        modifiedAt: const Clear(),
        digest: const Clear(),
      );

      expect(replaced.modifiedAt, equals(replacement));
      expect(replaced.digest, equals('def'));
      expect(cleared.modifiedAt, isNull);
      expect(cleared.digest, isNull);
    });

    test('round-trips a model with no date or digest', () {
      const model = OllamaModel(name: 'qwen', model: 'qwen', size: 1234);

      final restored = OllamaModel.fromJson(model.toJson());

      expect(restored.modifiedAt, isNull);
      expect(restored.digest, isNull);
    });

    test('copyWith updates non-nullable fields', () {
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2026, 3, 4),
        size: 1234,
        digest: 'abc',
      );

      final updated = model.copyWith(name: 'llama3:8b', size: 9999);

      expect(updated.name, equals('llama3:8b'));
      expect(updated.size, equals(9999));
      expect(updated.model, equals(model.model));
      expect(updated.modifiedAt, equals(model.modifiedAt));
      expect(updated.digest, equals(model.digest));
    });

    test('copyWith can clear details via patch', () {
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2026, 3, 4),
        size: 1234,
        digest: 'abc',
        details: const ModelDetails(family: 'llama'),
      );

      final updated = model.copyWith(details: const Value(null));

      expect(updated.details, isNull);
      expect(updated.name, equals(model.name));
    });

    test('ModelDetails copyWith can set fields to null', () {
      const details = ModelDetails(family: 'llama', parameterSize: '8B');

      final updated = details.copyWith(family: const Value(null));

      expect(updated.family, isNull);
      expect(updated.parameterSize, equals('8B'));
    });
  });

  group('ChatUpdate', () {
    test('isError reports error type', () {
      const update = ChatUpdate(type: ChatUpdateType.error);

      expect(update.isError, isTrue);
      expect(update.isComplete, isFalse);
    });

    test('isComplete reports complete type', () {
      const update = ChatUpdate(type: ChatUpdateType.complete);

      expect(update.isComplete, isTrue);
      expect(update.isError, isFalse);
    });
  });
}
