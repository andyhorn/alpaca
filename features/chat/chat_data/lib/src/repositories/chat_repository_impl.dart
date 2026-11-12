import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:patch/patch.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data_sources/chat_backend.dart';
import '../data_sources/local_storage.dart';

/// The key every server shared before the selection became per-URL. It is
/// still read as a fallback, but never written or deleted.
const String _legacySelectedModelKey = 'selected_model';

/// The most recent timestamp on [session], for ordering history.
DateTime _sessionTimestamp(domain.ChatSession session) =>
    session.updatedAt ?? session.createdAt;

/// Keeps chat sessions and the selected model for one server URL, and
/// delegates model listing and message streaming to a [ChatBackend].
class ChatRepositoryImpl implements domain.ChatRepository {
  final String baseUrl;
  final LocalStorage localStorage;
  final ChatBackend _backend;

  ChatRepositoryImpl({
    required this.baseUrl,
    required SharedPreferences prefs,
    required this._backend,
  }) : localStorage = LocalStorage(prefs);

  String get _selectedModelKey => 'selected_model:$baseUrl';

  @override
  Future<List<domain.OllamaModel>> listModels() => _backend.listModels();

  @override
  Future<int?> contextLength(String modelName) =>
      _backend.contextLength(modelName);

  @override
  Stream<domain.ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<domain.Message> history = const [],
    List<domain.ToolSpec> tools = const [],
    String? systemPrompt,
  }) {
    return _backend.sendMessage(
      message: message,
      modelName: modelName,
      history: history,
      tools: tools,
      systemPrompt: systemPrompt,
    );
  }

  @override
  Future<List<domain.ChatSession>> getChatHistory() async {
    final sessions = await localStorage.loadChatSessions();
    final ownSessions = [
      for (final session in sessions)
        if (session.serverUrl == null || session.serverUrl == baseUrl) session,
    ];
    ownSessions.sort(
      (a, b) => _sessionTimestamp(b).compareTo(_sessionTimestamp(a)),
    );
    return ownSessions;
  }

  @override
  Future<domain.ChatSession?> getChatSession(String sessionId) async {
    return localStorage.loadChatSession(sessionId);
  }

  @override
  Future<void> saveChatSession(domain.ChatSession session) async {
    final stored = session.serverUrl == null
        ? session.copyWith(serverUrl: Value(baseUrl))
        : session;
    await localStorage.saveChatSession(stored);
  }

  @override
  Future<void> deleteChatSession(String sessionId) async {
    await localStorage.deleteChatSession(sessionId);
  }

  @override
  Future<void> clearChatHistory() async {
    await localStorage.clearChatSessions();
  }

  @override
  Future<void> selectModel(String modelName) async {
    await localStorage.instance.setString(_selectedModelKey, modelName);
  }

  @override
  Future<String?> getSelectedModel() async {
    final preferences = localStorage.instance;
    return preferences.getString(_selectedModelKey) ??
        preferences.getString(_legacySelectedModelKey);
  }
}
