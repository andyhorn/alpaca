import 'package:chat_domain/chat_domain.dart' as domain;

enum ChatUpdateType { start, partial, response, tool, error, complete }

class ChatUpdate {
  final ChatUpdateType type;
  final String? content;
  final String? toolName;
  final String? toolArguments;
  final String? toolResult;
  final String? error;
  final bool done;

  const ChatUpdate({
    required this.type,
    this.content,
    this.toolName,
    this.toolArguments,
    this.toolResult,
    this.error,
    this.done = false,
  });

  bool get isError => type == ChatUpdateType.error;
  bool get isComplete => type == ChatUpdateType.complete;
}

abstract interface class ChatRepository {
  Future<List<domain.OllamaModel>> listModels();

  /// Sends [message] to [modelName] and streams the assistant response.
  ///
  /// [history] carries the earlier turns of the conversation so the model has
  /// context. [toolCalls] are forwarded to the Ollama tools API.
  Stream<domain.ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<domain.Message> history = const [],
    List<domain.ToolCall>? toolCalls,
  });

  Future<List<domain.ChatSession>> getChatHistory();

  Future<void> saveChatSession(domain.ChatSession session);

  Future<void> deleteChatSession(String sessionId);

  Future<void> clearChatHistory();

  Future<void> selectModel(String modelName);

  Future<String?> getSelectedModel();
}
