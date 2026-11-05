import 'package:chat_data/src/mappers/chat_session_mapper.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:ollama_client/ollama_client.dart';

void main() {
  group('ChatSessionMapper', () {
    final mapper = ChatSessionMapper();

    test('creates session from api messages', () {
      final messages = [
        ChatMessageDto(role: 'user', content: 'First'),
        ChatMessageDto(role: 'assistant', content: 'Second'),
      ];

      final session = mapper.fromApi('session-1', 'llama3', messages);

      expect(session.id, equals('session-1'));
      expect(session.model, equals('llama3'));
      expect(session.title, equals('First'));
      expect(session.messages, hasLength(2));
      expect(session.messages.first.role, equals(domain.Role.user));
    });

    test('uses default title when there are no messages', () {
      final session = mapper.fromApi('session-1', 'llama3', []);

      expect(session.title, equals('New chat'));
      expect(session.messages, isEmpty);
    });

    test('maps api message to domain message', () {
      final apiMessage = ChatMessageDto(role: 'system', content: 'Sys');

      final domainMessage = mapper.fromApiMessage(apiMessage);

      expect(domainMessage.role, equals(domain.Role.system));
      expect(domainMessage.content, equals('Sys'));
    });

    test('maps unknown roles to user', () {
      final apiMessage = ChatMessageDto(role: 'narrator', content: 'Once');

      final domainMessage = mapper.fromApiMessage(apiMessage);

      expect(domainMessage.role, equals(domain.Role.user));
    });

    test('maps domain messages to api messages', () {
      final session = domain.ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'T',
        messages: [domain.Message(role: domain.Role.user, content: 'Hi')],
        createdAt: DateTime.now(),
      );

      final apiMessages = mapper.toApiMessages(session);

      expect(apiMessages, hasLength(1));
      expect(apiMessages.first.role, equals('user'));
      expect(apiMessages.first.content, equals('Hi'));
    });

    test('maps domain message to api message', () {
      final domainMessage = domain.Message(
        role: domain.Role.assistant,
        content: 'A',
      );

      final apiMessage = mapper.toApiMessage(domainMessage);

      expect(apiMessage.role, equals('assistant'));
      expect(apiMessage.content, equals('A'));
    });
  });
}
