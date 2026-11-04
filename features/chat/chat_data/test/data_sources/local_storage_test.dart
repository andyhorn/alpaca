import 'package:chat_data/chat_data.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<LocalStorage> _createStorage({Map<String, Object> values = const {}}) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  return LocalStorage(prefs);
}

void main() {
  group('LocalStorage', () {
    test('save and load a chat session', () async {
      final storage = await _createStorage();
      final session = domain.ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Chat',
        messages: [
          domain.Message(
            id: 'm1',
            role: domain.Role.user,
            content: 'Hello',
          ),
        ],
        createdAt: DateTime.utc(2026, 1, 1),
      );

      await storage.saveChatSession(session);
      final loaded = await storage.loadChatSession('s1');

      expect(loaded, isNotNull);
      expect(loaded!.id, equals('s1'));
      expect(loaded.messages.first.content, equals('Hello'));
    });

    test('loadChatSession returns null when nothing is stored', () async {
      final storage = await _createStorage();

      final loaded = await storage.loadChatSession('s1');

      expect(loaded, isNull);
    });

    test('loadChatSessions returns a single stored session', () async {
      final storage = await _createStorage();
      final session = domain.ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Chat',
        messages: [],
        createdAt: DateTime.utc(2026, 1, 1),
      );

      await storage.saveChatSession(session);
      final sessions = await storage.loadChatSessions();

      expect(sessions, hasLength(1));
      expect(sessions.first.id, equals('s1'));
    });

    test('loadChatSessions returns empty list when nothing is stored', () async {
      final storage = await _createStorage();

      final sessions = await storage.loadChatSessions();

      expect(sessions, isEmpty);
    });

    test('clear removes stored sessions', () async {
      final storage = await _createStorage();
      final session = domain.ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Chat',
        messages: [],
        createdAt: DateTime.utc(2026, 1, 1),
      );

      await storage.saveChatSession(session);
      await storage.clear();
      final loaded = await storage.loadChatSession('s1');

      expect(loaded, isNull);
    });
  });
}
