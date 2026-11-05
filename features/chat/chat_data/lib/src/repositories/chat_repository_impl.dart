import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:ollama_client/ollama_client.dart';

import '../mappers/model_mapper.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../data_sources/local_storage.dart';

class ChatRepositoryImpl implements domain.ChatRepository {
  final String baseUrl;
  final LocalStorage localStorage;
  final OllamaClient _client;

  ChatRepositoryImpl({
    required this.baseUrl,
    required SharedPreferences prefs,
    OllamaClient? client,
  }) : localStorage = LocalStorage(prefs),
       _client = client ?? OllamaClient(Uri.parse(baseUrl));

  @override
  Future<List<domain.OllamaModel>> listModels() async {
    final dtos = await _client.listModels();
    return dtos.map((dto) => ModelMapper().fromApiModel(dto)).toList();
  }

  @override
  Stream<domain.ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<domain.Message> history = const [],
    List<domain.ToolCall>? toolCalls,
  }) async* {
    // Replay the earlier turns so the model keeps the conversation context.
    final messages = <ChatMessageDto>[
      for (final turn in history)
        ChatMessageDto(role: turn.role.value, content: turn.content),
      ChatMessageDto(role: 'user', content: message),
    ];
    // Stream chat response from Ollama.
    await for (final chunk in _client.chat(
      model: modelName,
      messages: messages,
    )) {
      if (chunk.message != null) {
        final role = chunk.message?.role ?? 'assistant';
        final content = chunk.message?.content ?? '';
        final type = role == 'assistant'
            ? domain.ChatUpdateType.response
            : domain.ChatUpdateType.partial;
        yield domain.ChatUpdate(type: type, content: content, done: chunk.done);
      }
      if (chunk.done) {
        yield domain.ChatUpdate(
          type: domain.ChatUpdateType.complete,
          done: true,
        );
        break;
      }
    }
  }

  @override
  Future<List<domain.ChatSession>> getChatHistory() async {
    // Load saved sessions from local storage.
    return await localStorage.loadChatSessions();
  }

  @override
  Future<void> saveChatSession(domain.ChatSession session) async {
    await localStorage.saveChatSession(session);
  }

  @override
  Future<void> deleteChatSession(String sessionId) async {}

  @override
  Future<void> clearChatHistory() async {
    await localStorage.clear();
  }

  @override
  Future<void> selectModel(String modelName) async {
    // Persist selected model in SharedPreferences.
    await localStorage.instance.setString('selected_model', modelName);
  }

  @override
  Future<String?> getSelectedModel() async {
    return localStorage.instance.getString('selected_model');
  }
}
