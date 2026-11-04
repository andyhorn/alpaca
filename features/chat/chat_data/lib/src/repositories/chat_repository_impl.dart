import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:shared_preferences/shared_preferences.dart';

import '../data_sources/local_storage.dart';

class ChatRepositoryImpl implements domain.ChatRepository {
  final String baseUrl;
  final LocalStorage localStorage;

  ChatRepositoryImpl({
    required this.baseUrl,
    required SharedPreferences prefs,
  }) : localStorage = LocalStorage(prefs);

  @override
  Future<List<domain.OllamaModel>> listModels() async {
    return [];
  }

  @override
  Stream<domain.ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<domain.ToolCall>? toolCalls,
  }) async* {
    yield domain.ChatUpdate(type: domain.ChatUpdateType.complete);
  }

  @override
  Future<List<domain.ChatSession>> getChatHistory() async {
    return [];
  }

  @override
  Future<void> saveChatSession(domain.ChatSession session) async {}

  @override
  Future<void> deleteChatSession(String sessionId) async {}

  @override
  Future<void> clearChatHistory() async {
    await localStorage.clear();
  }

  @override
  Future<void> selectModel(String modelName) async {}

  @override
  Future<String?> getSelectedModel() async {
    return null;
  }
}
