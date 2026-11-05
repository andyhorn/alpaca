import 'package:chat_data/src/repositories/chat_repository_impl.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:ollama_client/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeOllamaClient extends OllamaClient {
  _FakeOllamaClient() : super(Uri.parse('http://localhost'));

  List<ChatMessageDto>? lastMessages;

  @override
  Future<List<OllamaModelDto>> listModels() async => [];

  @override
  Stream<ChatChunkDto> chat({
    required String model,
    required List<ChatMessageDto> messages,
    List<ToolDto>? tools,
  }) async* {
    lastMessages = messages;
    yield ChatChunkDto(
      model: model,
      message: ChatMessageDto(role: 'assistant', content: 'Hi'),
      done: true,
    );
  }
}

void main() {
  group('ChatRepositoryImpl', () {
    test('listModels returns empty list', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        client: _FakeOllamaClient(),
      );

      final models = await repository.listModels();

      expect(models, isEmpty);
    });

    test('sendMessage yields a complete update', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        client: _FakeOllamaClient(),
      );

      final updates = await repository
          .sendMessage(message: 'Hi', modelName: 'llama3')
          .toList();

      expect(updates, hasLength(2));
      expect(updates.last.type, equals(domain.ChatUpdateType.complete));
    });

    test('sendMessage replays history before the new message', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeOllamaClient();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        client: client,
      );

      await repository
          .sendMessage(
            message: 'Follow-up',
            modelName: 'llama3',
            history: [
              domain.Message(role: domain.Role.user, content: 'Hi'),
              domain.Message(role: domain.Role.assistant, content: 'Hello'),
            ],
          )
          .toList();

      expect(
        client.lastMessages?.map((message) => message.role),
        equals(['user', 'assistant', 'user']),
      );
      expect(
        client.lastMessages?.map((message) => message.content),
        equals(['Hi', 'Hello', 'Follow-up']),
      );
    });

    test('getChatHistory returns empty list', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        client: _FakeOllamaClient(),
      );

      final sessions = await repository.getChatHistory();

      expect(sessions, isEmpty);
    });

    test('saveChatSession completes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        client: _FakeOllamaClient(),
      );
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
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        client: _FakeOllamaClient(),
      );

      await expectLater(repository.deleteChatSession('s1'), completes);
    });

    test('selectModel completes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        client: _FakeOllamaClient(),
      );

      await expectLater(repository.selectModel('llama3'), completes);
    });

    test('getSelectedModel returns null', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        client: _FakeOllamaClient(),
      );

      final selected = await repository.getSelectedModel();

      expect(selected, isNull);
    });

    test('clearChatHistory clears local storage', () async {
      SharedPreferences.setMockInitialValues({'some-key': 'value'});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        client: _FakeOllamaClient(),
      );

      await repository.clearChatHistory();

      expect(prefs.getKeys(), isEmpty);
    });
  });
}
