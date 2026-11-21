import 'dart:async';

import 'package:chat_domain/chat_domain.dart';
import 'package:patch/patch.dart';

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
    this.baseUrl,
  });

  List<OllamaModel> models;
  String? storedModel;
  List<String> chunks;

  /// Backfills a null [ChatSession.serverUrl] on save, as the production
  /// repository does.
  String? baseUrl;

  /// The model id stamped on every content and thinking update as
  /// [ChatUpdate.servedBy]; null leaves it unset.
  String? servedBy;

  /// The usage carried on the final complete marker; null leaves it unset.
  TokenUsage? completeUsage;

  /// The summed usage carried on the final complete marker; null leaves it
  /// unset.
  TokenUsage? completeTotalUsage;

  /// Reasoning-trace deltas yielded before [chunks], as thinking-capable
  /// models stream them.
  List<String> thinkingChunks = const [];
  Object? listError;
  Object? sendError;

  /// The value [contextLength] returns for every model.
  int? contextLengthResult;

  /// The model names [contextLength] was called with, in order.
  final List<String> contextLengthCalls = [];

  /// Tool updates yielded after [chunks], mimicking what the real tool loop
  /// emits between the streamed text and the final complete marker.
  List<ChatUpdate> toolUpdates = const [];

  /// When set, [sendMessage] pauses this long after each content chunk so a
  /// test can observe (or close the bloc during) an in-flight send.
  Duration? sendDelay;

  /// When set, [sendMessage] pauses after each content chunk until the
  /// completer completes, so a test can hold an in-flight send open.
  Completer<void>? chunkGate;

  /// When set, [sendMessage] emits nothing until the completer completes, so
  /// a test can stop a send before its first chunk.
  Completer<void>? startGate;

  /// True once a [sendMessage] stream's listener cancels it mid-send.
  bool sendStreamCancelled = false;

  final List<ChatMessageCall> sendCalls = [];

  /// In-memory session storage backing the persistence use cases.
  List<ChatSession> storedSessions = [];

  /// Thrown by [getChatHistory] and [getChatSession] when set, simulating
  /// unreadable storage.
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
    String? systemPrompt,
  }) {
    sendCalls.add(
      ChatMessageCall(
        message: message,
        modelName: modelName,
        history: history,
        tools: tools,
        systemPrompt: systemPrompt,
      ),
    );
    var cancelled = false;
    final controller = StreamController<ChatUpdate>(
      onCancel: () {
        cancelled = true;
        sendStreamCancelled = true;
        return Future<void>.value();
      },
    );
    unawaited(_pump(controller, () => cancelled));
    return controller.stream;
  }

  Future<void> _pump(
    StreamController<ChatUpdate> controller,
    bool Function() isCancelled,
  ) async {
    try {
      if (startGate case final gate?) {
        await gate.future;
        if (isCancelled()) return;
      }
      for (final chunk in chunks) {
        if (isCancelled()) return;
        controller.add(
          ChatUpdate(type: .response, content: chunk, servedBy: servedBy),
        );
        if (chunkGate case final gate?) {
          await gate.future;
          if (isCancelled()) return;
        } else if (sendDelay != null) {
          await Future<void>.delayed(sendDelay!);
        }
      }
      if (isCancelled()) return;
      for (final delta in thinkingChunks) {
        controller.add(
          ChatUpdate(type: .response, thinking: delta, servedBy: servedBy),
        );
      }
      for (final update in toolUpdates) {
        controller.add(update);
      }
      if (sendError case final error?) throw error;
      controller.add(
        ChatUpdate(
          type: ChatUpdateType.complete,
          done: true,
          usage: completeUsage,
          totalUsage: completeTotalUsage,
        ),
      );
    } catch (error) {
      if (!isCancelled()) controller.addError(error);
    } finally {
      await controller.close();
    }
  }

  @override
  Future<List<ChatSession>> getChatHistory() async {
    if (loadSessionsError case final error?) throw error;
    return List.of(storedSessions);
  }

  @override
  Future<ChatSession?> getChatSession(String sessionId) async {
    if (loadSessionsError case final error?) throw error;
    for (final session in storedSessions) {
      if (session.id == sessionId) return session;
    }
    return null;
  }

  @override
  Future<void> saveChatSession(ChatSession session) async {
    final stored = session.serverUrl == null
        ? session.copyWith(serverUrl: Value(baseUrl))
        : session;
    storedSessions
      ..removeWhere((item) => item.id == stored.id)
      ..add(stored);
  }

  /// When set, [deleteChatSession] waits this long before deleting, so an
  /// unserialized save can land in between.
  Duration? deleteDelay;

  /// Thrown by [deleteChatSession] when set.
  Object? deleteError;

  final List<String> deletedSessionIds = [];

  @override
  Future<void> deleteChatSession(String sessionId) async {
    if (deleteDelay case final delay?) await Future<void>.delayed(delay);
    if (deleteError case final error?) throw error;
    deletedSessionIds.add(sessionId);
    storedSessions.removeWhere((stored) => stored.id == sessionId);
  }

  @override
  Future<void> clearChatHistory() async {
    storedSessions.clear();
  }

  @override
  Future<void> selectModel(String modelName) async {
    storedModel = modelName;
  }

  @override
  Future<String?> getSelectedModel() async => storedModel;

  @override
  Future<int?> contextLength(String modelName) async {
    contextLengthCalls.add(modelName);
    return contextLengthResult;
  }
}

/// A single `sendMessage` call recorded by [FakeChatRepository].
class ChatMessageCall {
  const ChatMessageCall({
    required this.message,
    required this.modelName,
    required this.history,
    required this.tools,
    this.systemPrompt,
  });

  final String message;
  final String modelName;
  final List<Message> history;
  final List<ToolSpec> tools;
  final String? systemPrompt;
}
