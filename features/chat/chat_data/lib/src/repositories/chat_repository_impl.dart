import 'dart:convert';

import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:ollama_client/ollama_client.dart';
import 'package:patch/patch.dart';
import 'package:uuid/uuid.dart';

import '../mappers/model_mapper.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../data_sources/local_storage.dart';

/// Wire tool-call arguments arrive as a JSON-encoded string or a decoded
/// object depending on endpoint and version; the domain keeps the string form.
String _argumentsForDomain(Object? arguments) {
  if (arguments is String) return arguments;
  try {
    return jsonEncode(arguments);
  } on JsonUnsupportedObjectError {
    return '$arguments';
  }
}

/// Outgoing assistant tool_calls use the decoded object form Ollama accepts.
Object? _argumentsForWire(String arguments) {
  try {
    return jsonDecode(arguments);
  } on FormatException {
    return arguments;
  }
}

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
            function: FunctionCallDto(
              name: call.name,
              arguments: _argumentsForWire(call.arguments),
            ),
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

/// The most recent timestamp on [session], for ordering history.
DateTime _sessionTimestamp(domain.ChatSession session) =>
    session.updatedAt ?? session.createdAt;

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
    String? systemPrompt,
  }) async* {
    // Replay the earlier turns so the model keeps the conversation context;
    // tool-call and tool-result turns keep their payloads so Ollama can match
    // results to the calls it issued.
    final messages = [
      if (systemPrompt case final prompt? when prompt.trim().isNotEmpty)
        ChatMessageDto(role: 'system', content: prompt),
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
        // function invocation instead of text. Native Ollama tool calls omit
        // the id, so one is synthesized to key the result to its call.
        for (final call in chunkMessage.toolCalls ?? const <ToolCallDto>[]) {
          yield domain.ChatUpdate(
            type: domain.ChatUpdateType.tool,
            toolCallId: call.id ?? const Uuid().v4(),
            toolName: call.function.name,
            toolArguments: _argumentsForDomain(call.function.arguments),
          );
        }
        final content = chunkMessage.content;
        final thinking = chunkMessage.thinking;
        if ((content != null && content.isNotEmpty) ||
            (thinking != null && thinking.isNotEmpty)) {
          // Thinking-capable models stream their reasoning before (or instead
          // of) the answer text.
          final type = chunkMessage.role == 'assistant'
              ? domain.ChatUpdateType.response
              : domain.ChatUpdateType.partial;
          yield domain.ChatUpdate(
            type: type,
            content: content,
            thinking: thinking,
            done: chunk.done,
          );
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
    final sessions = await localStorage.loadChatSessions();
    final ownSessions = [
      for (final session in sessions)
        if (session.serverUrl == null || session.serverUrl == baseUrl)
          session,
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
    // Persist selected model in SharedPreferences.
    await localStorage.instance.setString('selected_model', modelName);
  }

  @override
  Future<String?> getSelectedModel() async {
    return localStorage.instance.getString('selected_model');
  }
}
