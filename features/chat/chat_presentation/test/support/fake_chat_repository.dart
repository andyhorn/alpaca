import 'package:chat_domain/chat_domain.dart';

/// Builds an [OllamaModel] with sensible defaults for tests.
OllamaModel testModel(String name) {
  return OllamaModel(
    name: name,
    model: name,
    modifiedAt: DateTime(2025),
    size: 1024,
    digest: 'digest-$name',
  );
}

/// A configurable in-memory [ChatRepository] for bloc and widget tests.
class FakeChatRepository implements ChatRepository {
  FakeChatRepository({
    this.models = const [],
    this.storedModel,
    this.chunks = const ['Hello', ' there'],
    this.listError,
    this.sendError,
  });

  List<OllamaModel> models;
  String? storedModel;
  List<String> chunks;

  /// Reasoning-trace deltas yielded before [chunks], as thinking-capable
  /// models stream them.
  List<String> thinkingChunks = const [];
  Object? listError;
  Object? sendError;

  /// Tool updates yielded after [chunks], mimicking what the real tool loop
  /// emits between the streamed text and the final complete marker.
  List<ChatUpdate> toolUpdates = const [];

  bool clearCalled = false;
  final List<ChatMessageCall> sendCalls = [];

  /// In-memory session storage backing the persistence use cases.
  List<ChatSession> storedSessions = [];

  /// Thrown by [getChatHistory] when set, simulating unreadable storage.
  Object? loadSessionsError;

  @override
  Future<List<OllamaModel>> listModels() async {
    if (listError case final error?) throw error;
    return models;
  }

  @override
  Stream<ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<Message> history = const [],
    List<ToolSpec> tools = const [],
  }) async* {
    sendCalls.add(
      ChatMessageCall(
        message: message,
        modelName: modelName,
        history: history,
        tools: tools,
      ),
    );
    for (final chunk in chunks) {
      yield ChatUpdate(type: ChatUpdateType.response, content: chunk);
    }
    for (final delta in thinkingChunks) {
      yield ChatUpdate(type: ChatUpdateType.response, thinking: delta);
    }
    yield* Stream.fromIterable(toolUpdates);
    if (sendError case final error?) throw error;
    yield const ChatUpdate(type: ChatUpdateType.complete, done: true);
  }

  @override
  Future<List<ChatSession>> getChatHistory() async {
    if (loadSessionsError case final error?) throw error;
    return storedSessions;
  }

  @override
  Future<ChatSession?> getChatSession(String sessionId) async {
    for (final session in storedSessions) {
      if (session.id == sessionId) return session;
    }
    return null;
  }

  @override
  Future<void> saveChatSession(ChatSession session) async {
    storedSessions
      ..removeWhere((stored) => stored.id == session.id)
      ..add(session);
  }

  @override
  Future<void> deleteChatSession(String sessionId) async {
    storedSessions.removeWhere((stored) => stored.id == sessionId);
  }

  @override
  Future<void> clearChatHistory() async {
    clearCalled = true;
    storedSessions.clear();
  }

  @override
  Future<void> selectModel(String modelName) async {
    storedModel = modelName;
  }

  @override
  Future<String?> getSelectedModel() async => storedModel;
}

/// A single `sendMessage` call recorded by [FakeChatRepository].
class ChatMessageCall {
  const ChatMessageCall({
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
