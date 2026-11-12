import 'package:chat_data/src/mappers/message_mapper.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:ollama_client/ollama_client.dart';

void main() {
  group('MessageMapper', () {
    final mapper = MessageMapper();

    test('maps api message to domain message', () {
      final apiMessage = ChatMessageDto(role: 'assistant', content: 'Hello');

      final domainMessage = mapper.fromApiMessage(apiMessage);

      expect(domainMessage.role, equals(domain.Role.assistant));
      expect(domainMessage.content, equals('Hello'));
    });

    test('maps unknown role to user', () {
      final apiMessage = ChatMessageDto(role: 'unknown', content: 'Hmm');

      final domainMessage = mapper.fromApiMessage(apiMessage);

      expect(domainMessage.role, equals(domain.Role.user));
    });

    test('maps domain message to api message using role value', () {
      final domainMessage = domain.Message(
        role: domain.Role.system,
        content: 'System',
      );

      final apiMessage = mapper.toApiMessage(domainMessage);

      expect(apiMessage.role, equals('system'));
      expect(apiMessage.content, equals('System'));
    });

    test('never sends usage to the server', () {
      final domainMessage = domain.Message(
        role: domain.Role.assistant,
        content: 'Hi',
        usage: const domain.TokenUsage(promptTokens: 1, completionTokens: 2),
        totalUsage: const domain.TokenUsage(
          promptTokens: 3,
          completionTokens: 4,
        ),
      );

      final json = mapper.toApiMessage(domainMessage).toJson();

      expect(json.containsKey('usage'), isFalse);
      expect(json.containsKey('totalUsage'), isFalse);
      expect(json.keys, everyElement(isNot(contains('token'))));
    });
  });
}
