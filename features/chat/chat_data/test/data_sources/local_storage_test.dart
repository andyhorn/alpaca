import 'dart:convert';

import 'package:chat_data/chat_data.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:patch/patch.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<LocalStorage> _createStorage({
  Map<String, Object> values = const {},
}) async {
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
          domain.Message(id: 'm1', role: domain.Role.user, content: 'Hello'),
        ],
        createdAt: DateTime.utc(2026, 1, 1),
      );

      await storage.saveChatSession(session);
      final loaded = await storage.loadChatSession('s1');

      expect(loaded, isNotNull);
      expect(loaded!.id, equals('s1'));
      expect(loaded.messages.first.content, equals('Hello'));
    });

    test('keeps the stopped flag across save and load', () async {
      final storage = await _createStorage();
      final session = domain.ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Chat',
        messages: [
          domain.Message(id: 'm1', role: domain.Role.user, content: 'Hello'),
          domain.Message(
            id: 'm2',
            role: domain.Role.assistant,
            content: 'Cut',
            stopped: true,
          ),
        ],
        createdAt: DateTime.utc(2026, 1, 1),
      );

      await storage.saveChatSession(session);
      final loaded = await storage.loadChatSession('s1');

      expect(loaded!.messages.map((m) => m.stopped), [false, true]);
    });

    test('loads a stored message that has no stopped key', () async {
      final storage = await _createStorage(
        values: {
          'chat_sessions': jsonEncode([
            {
              'id': 's1',
              'model': 'llama3',
              'title': 'Chat',
              'messages': [
                {
                  'id': 'm1',
                  'role': 'assistant',
                  'content': 'Old reply',
                  'createdAt': '2026-01-02T03:04:05.000Z',
                },
              ],
              'createdAt': '2026-01-01T00:00:00.000Z',
            },
          ]),
        },
      );

      final loaded = await storage.loadChatSession('s1');

      expect(loaded!.messages.single.content, 'Old reply');
      expect(loaded.messages.single.stopped, isFalse);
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

    test(
      'loadChatSessions returns empty list when nothing is stored',
      () async {
        final storage = await _createStorage();

        final sessions = await storage.loadChatSessions();

        expect(sessions, isEmpty);
      },
    );

    test('saveChatSession upserts by id instead of overwriting others',
        () async {
      final storage = await _createStorage();
      final first = domain.ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'First',
        messages: [],
        createdAt: DateTime.utc(2026, 1, 1),
      );
      final second = domain.ChatSession(
        id: 's2',
        model: 'llama3',
        title: 'Second',
        messages: [],
        createdAt: DateTime.utc(2026, 1, 2),
      );

      await storage.saveChatSession(first);
      await storage.saveChatSession(second);
      final updated = first.copyWith(updatedAt: Value(DateTime.utc(2026, 1, 3)));
      await storage.saveChatSession(updated);

      final sessions = await storage.loadChatSessions();
      expect(sessions, hasLength(2));
      final storedFirst = sessions.firstWhere((s) => s.id == 's1');
      expect(storedFirst.updatedAt, DateTime.utc(2026, 1, 3));
      expect(sessions.firstWhere((s) => s.id == 's2').title, 'Second');
    });

    test('deleteChatSession removes only the matching session', () async {
      final storage = await _createStorage();
      for (final id in ['s1', 's2']) {
        await storage.saveChatSession(
          domain.ChatSession(
            id: id,
            model: 'llama3',
            title: 'Chat $id',
            messages: [],
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
      }

      await storage.deleteChatSession('s1');

      final sessions = await storage.loadChatSessions();
      expect(sessions.map((s) => s.id), ['s2']);
    });

    test('deleting an unknown session leaves storage untouched', () async {
      final storage = await _createStorage();
      await storage.saveChatSession(
        domain.ChatSession(
          id: 's1',
          model: 'llama3',
          title: 'Chat',
          messages: [],
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      );

      await storage.deleteChatSession('nope');

      final sessions = await storage.loadChatSessions();
      expect(sessions, hasLength(1));
    });

    test('loadChatSessions tolerates a legacy single-object payload', () async {
      final session = domain.ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Chat',
        messages: [],
        createdAt: DateTime.utc(2026, 1, 1),
      );
      final storage = await _createStorage(
        values: {
          'chat_sessions': jsonEncode(session.toJson()),
        },
      );

      final sessions = await storage.loadChatSessions();

      expect(sessions, hasLength(1));
      expect(sessions.single.id, 's1');
    });

    test('clearChatSessions removes sessions but keeps other preferences',
        () async {
      final storage = await _createStorage(
        values: {
          'ollama_server_url': 'http://192.168.1.10:11434',
          'selected_model': 'llama3',
        },
      );
      await storage.saveChatSession(
        domain.ChatSession(
          id: 's1',
          model: 'llama3',
          title: 'Chat',
          messages: [],
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      );

      await storage.clearChatSessions();

      final loaded = await storage.loadChatSession('s1');
      expect(loaded, isNull);
      expect(
        storage.instance.getString('ollama_server_url'),
        'http://192.168.1.10:11434',
      );
      expect(storage.instance.getString('selected_model'), 'llama3');
    });
  });
}
