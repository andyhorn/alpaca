import 'package:chat_data/chat_data.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MessageMapper', () {
    final mapper = MessageMapper();

    test('maps api message to domain message', () {
      final apiMessage = ChatMessage(role: 'assistant', content: 'Hello');

      final domainMessage = mapper.fromApiMessage(apiMessage);

      expect(domainMessage.role, equals(domain.Role.assistant));
      expect(domainMessage.content, equals('Hello'));
    });

    test('maps unknown role to user', () {
      final apiMessage = ChatMessage(role: 'unknown', content: 'Hmm');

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
  });
}
