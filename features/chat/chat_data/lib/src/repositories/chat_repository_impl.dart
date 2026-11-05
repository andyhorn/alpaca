import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:ollama_client/ollama_client.dart';

import '../mappers/model_mapper.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../data_sources/local_storage.dart';

/// Maps a domain message to the Ollama chat DTO, keeping tool payloads.
ChatMessageDto _messageDto(domain.Message turn) {
  if (turn.role == domain.Role.tool) {
    return ChatMessageDto(role: turn.role.value, content: turn.content);
  }
  final calls = turn.toolCalls;
  if (turn.role == domain.Role.assistant && calls != null && calls.isNotEmpty) {
    return ChatMessageDto(
      role: turn.role.value,
      content: turn.content.isEmpty ? null : turn.content,
      toolCalls: [
        for (final call in calls)
          ToolCallDto(
            id: call.id,
            type: 'function',
            function: FunctionCallDto(name: call.name, arguments: call.arguments),
          ),
      ],
    );
  }
  return ChatMessageDto(role: turn.role.value, content: turn.content);
}

/// Advertises the requested tools to Ollama, or `null` for a plain chat call.
List<ToolDto>? _toolDtos(List<domain.ToolSpec>? specs) {
  if (specs == null || specs.isEmpty) return null;
  return [
    for (final spec in specs)
      ToolDto(
        function: ToolFunctionDto(
          name: spec.name,
          description: spec.description,
          parameters: spec.parameters.isEmpty ? null : spec.parameters,
        ),
      ),
  ];
}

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
    List<domain.ToolSpec> tools = const [],
  }) async* {
    // Replay the earlier turns so the model keeps the conversation context;
    // tool-call and tool-result turns keep their payloads so Ollama can match
    // results to the calls it issued.
    final messages = [
      for (final turn in history) _messageDto(turn),
      // An empty message continues a turn whose tool results are already in
      // the replayed history, so no extra user turn is appended.
      if (message.isNotEmpty) ChatMessageDto(role: 'user', content: message),
    ];
    // Stream chat response from Ollama.
    await for (final chunk in _client.chat(
      model: modelName,
      messages: messages,
      tools: _toolDtos(tools),
    )) {
      if (chunk.message case final chunkMessage?) {
        // A tool-calling chunk skips content updates; the model handed back a
        // function invocation instead of text.
        for (final call in chunkMessage.toolCalls ?? const <ToolCallDto>[]) {
          yield domain.ChatUpdate(
            type: domain.ChatUpdateType.tool,
            toolCallId: call.id,
            toolName: call.function.name,
            toolArguments: call.function.arguments,
          );
        }
        if (chunkMessage.content case final content? when content.isNotEmpty) {
          final role = chunkMessage.role;
          final type = role == 'assistant'
              ? domain.ChatUpdateType.response
              : domain.ChatUpdateType.partial;
          yield domain.ChatUpdate(type: type, content: content, done: chunk.done);
        }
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
