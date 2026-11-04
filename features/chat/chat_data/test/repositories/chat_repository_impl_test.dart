import 'package:chat_data/chat_data.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ChatRepositoryImpl', () {
    test('listModels returns empty list', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(baseUrl: 'http://localhost', prefs: prefs);

      final models = await repository.listModels();

      expect(models, isEmpty);
    });

    test('sendMessage yields a complete update', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(baseUrl: 'http://localhost', prefs: prefs);

      final updates = await repository
          .sendMessage(message: 'Hi', modelName: 'llama3')
          .toList();

      expect(updates, hasLength(1));
      expect(updates.first.type, equals(domain.ChatUpdateType.complete));
    });

    test('getChatHistory returns empty list', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(baseUrl: 'http://localhost', prefs: prefs);

      final sessions = await repository.getChatHistory();

      expect(sessions, isEmpty);
    });

    test('saveChatSession completes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(baseUrl: 'http://localhost', prefs: prefs);
      final session = domain.ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Chat',
        messages: [],
        createdAt: DateTime.now(),
      );

      await expectLater(repository.saveChatSession(session), completes);
    });

    test('deleteChatSession completes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(baseUrl: 'http://localhost', prefs: prefs);

      await expectLater(repository.deleteChatSession('s1'), completes);
    });

    test('selectModel completes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(baseUrl: 'http://localhost', prefs: prefs);

      await expectLater(repository.selectModel('llama3'), completes);
    });

    test('getSelectedModel returns null', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(baseUrl: 'http://localhost', prefs: prefs);

      final selected = await repository.getSelectedModel();

      expect(selected, isNull);
    });

    test('clearChatHistory clears local storage', () async {
      SharedPreferences.setMockInitialValues({'some-key': 'value'});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(baseUrl: 'http://localhost', prefs: prefs);

      await repository.clearChatHistory();

      expect(prefs.getKeys(), isEmpty);
    });
  });
}
