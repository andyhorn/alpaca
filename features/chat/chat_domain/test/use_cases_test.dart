import 'package:chat_domain/chat_domain.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeChatRepository implements ChatRepository {
  final List<OllamaModel> modelsToReturn = [];
  final List<ChatSession> sessionsToReturn = [];
  ChatSession? sessionToReturn;
  final List<ChatUpdate> updatesToYield = [];

  String? selectedModelName;
  String? deletedSessionId;
  ChatSession? savedSession;
  bool historyCleared = false;

  final List<_SendMessageCall> sendMessageCalls = [];

  @override
  Future<List<OllamaModel>> listModels() async => modelsToReturn;

  @override
  Stream<ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<Message> history = const [],
    List<ToolSpec> tools = const [],
    String? systemPrompt,
  }) async* {
    sendMessageCalls.add(
      _SendMessageCall(
        message: message,
        modelName: modelName,
        history: history,
        tools: tools,
      ),
    );
    for (final update in updatesToYield) {
      yield update;
    }
  }

  @override
  Future<List<ChatSession>> getChatHistory() async => sessionsToReturn;

  @override
  Future<ChatSession?> getChatSession(String sessionId) async => sessionToReturn;

  @override
  Future<void> saveChatSession(ChatSession session) async {
    savedSession = session;
  }

  @override
  Future<void> deleteChatSession(String sessionId) async {
    deletedSessionId = sessionId;
  }

  @override
  Future<void> clearChatHistory() async {
    historyCleared = true;
  }

  @override
  Future<void> selectModel(String modelName) async {
    selectedModelName = modelName;
  }

  @override
  Future<String?> getSelectedModel() async => selectedModelName;

  int? contextLengthResult;
  String? contextLengthModel;

  @override
  Future<int?> contextLength(String modelName) async {
    contextLengthModel = modelName;
    return contextLengthResult;
  }
}

class _SendMessageCall {
  _SendMessageCall({
    required this.message,
    required this.modelName,
    required this.history,
    required this.tools,
  });

  final String message;
  final String modelName;
  final List<Message> history;
  final List<ToolSpec> tools;
}

void main() {
  late _FakeChatRepository repository;

  setUp(() {
    repository = _FakeChatRepository();
  });

  group('ListModels', () {
    test('returns models from repository', () async {
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.now(),
        size: 100,
        digest: 'd',
      );
      repository.modelsToReturn.add(model);
      final useCase = ListModels(repository);

      final result = await useCase();

      expect(result, equals([model]));
    });
  });

  group('GetChatHistory', () {
    test('returns sessions from repository', () async {
      final session = ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Chat',
        messages: [],
        createdAt: DateTime.now(),
      );
      repository.sessionsToReturn.add(session);
      final useCase = GetChatHistory(repository);

      final result = await useCase();

      expect(result, equals([session]));
    });
  });

  group('GetChatSession', () {
    test('returns the session from the repository', () async {
      final session = ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Chat',
        messages: [],
        createdAt: DateTime.now(),
      );
      repository.sessionToReturn = session;
      final useCase = GetChatSession(repository);

      final result = await useCase('s1');

      expect(result, equals(session));
    });

    test('returns null when the repository returns null', () async {
      final useCase = GetChatSession(repository);

      final result = await useCase('unknown');

      expect(result, isNull);
    });
  });

  group('SaveChatSession', () {
    test('forwards session to repository', () async {
      final session = ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Chat',
        messages: [],
        createdAt: DateTime.now(),
      );
      final useCase = SaveChatSession(repository);

      await useCase(session);

      expect(repository.savedSession, equals(session));
    });
  });

  group('DeleteChatSession', () {
    test('forwards session id to repository', () async {
      const sessionId = 's1';
      final useCase = DeleteChatSession(repository);

      await useCase(sessionId);

      expect(repository.deletedSessionId, equals(sessionId));
    });
  });

  group('SelectModel', () {
    test('forwards model name to repository', () async {
      const modelName = 'llama3';
      final useCase = SelectModel(repository);

      await useCase(modelName);

      expect(repository.selectedModelName, equals(modelName));
    });
  });

  group('GetContextLength', () {
    test('returns the repository context length for the model', () async {
      repository.contextLengthResult = 8192;
      final useCase = GetContextLength(repository);

      final result = await useCase('llama3');

      expect(result, equals(8192));
      expect(repository.contextLengthModel, equals('llama3'));
    });

    test('returns null when the repository does not know the model', () async {
      final useCase = GetContextLength(repository);

      expect(await useCase('llama3'), isNull);
    });
  });

  group('GetSelectedModel', () {
    test('returns the persisted model name', () async {
      repository.selectedModelName = 'llama3';
      final useCase = GetSelectedModel(repository);

      final result = await useCase();

      expect(result, equals('llama3'));
    });
  });

  group('SendMessage', () {
    test('forwards request to repository and yields updates', () async {
      repository.updatesToYield.add(
        const ChatUpdate(type: ChatUpdateType.partial, content: 'Hello'),
      );
      repository.updatesToYield.add(
        const ChatUpdate(type: ChatUpdateType.complete),
      );
      final useCase = SendMessage(repository);
      const request = SendMessageRequest(
        sessionId: 's1',
        message: 'Hi',
        modelName: 'llama3',
      );

      final updates = await useCase(request).toList();

      expect(updates, hasLength(2));
      expect(updates.first.type, equals(ChatUpdateType.partial));
      expect(repository.sendMessageCalls, hasLength(1));
      expect(repository.sendMessageCalls.first.message, equals('Hi'));
      expect(repository.sendMessageCalls.first.modelName, equals('llama3'));
    });

    test('forwards conversation history to the repository', () async {
      final useCase = SendMessage(repository);
      final history = [
        Message(role: Role.user, content: 'Earlier question'),
        Message(role: Role.assistant, content: 'Earlier answer'),
      ];
      final request = SendMessageRequest(
        sessionId: 's1',
        message: 'Follow-up',
        modelName: 'llama3',
        history: history,
      );

      await useCase(request).toList();

      expect(repository.sendMessageCalls, hasLength(1));
      expect(repository.sendMessageCalls.first.history, equals(history));
    });
  });
}
