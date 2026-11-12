import 'package:chat_domain/chat_domain.dart' as domain;

enum ChatUpdateType { start, partial, response, tool, error, complete }

class ChatUpdate {
  final ChatUpdateType type;
  final String? content;

  /// The model's reasoning trace, when [type] is [ChatUpdateType.response] or
  /// [ChatUpdateType.partial] from a thinking-capable model.
  final String? thinking;
  final String? toolName;
  final String? toolArguments;
  final String? toolResult;
  final String? error;
  final bool done;

  /// The id of the model that actually served the response, when the backend
  /// reports it. Set on content and thinking updates so the caller can warn
  /// when it differs from the model it asked for.
  final String? servedBy;

  /// The id of the model-issued tool call, when [type] is
  /// [ChatUpdateType.tool].
  final String? toolCallId;

  /// Whether the tool succeeded, when [type] is [ChatUpdateType.tool] and the
  /// call has executed (non-null [toolResult]).
  final bool? toolSuccess;

  /// The tokens the server reported for the request, when [type] is
  /// [ChatUpdateType.complete] and the server reports them.
  final domain.TokenUsage? usage;

  /// The usage summed over every request made for this reply, when
  /// [type] is [ChatUpdateType.complete]. Null when there was only one
  /// request (then [usage] is the total) or when no request reported usage.
  /// It can be set while [usage] is null, when only earlier requests
  /// reported.
  final domain.TokenUsage? totalUsage;

  const ChatUpdate({
    required this.type,
    this.content,
    this.thinking,
    this.toolName,
    this.toolArguments,
    this.toolResult,
    this.error,
    this.done = false,
    this.servedBy,
    this.toolCallId,
    this.toolSuccess,
    this.usage,
    this.totalUsage,
  });

  bool get isError => type == ChatUpdateType.error;
  bool get isComplete => type == ChatUpdateType.complete;
}

abstract interface class ChatRepository {
  Future<List<domain.OllamaModel>> listModels();

  /// Sends [message] to [modelName] and streams the assistant response.
  ///
  /// [history] carries the earlier turns of the conversation so the model has
  /// context. An empty [message] sends no user turn (used to continue a turn
  /// whose tool results are already in [history]). [tools] are advertised to
  /// the backend's tools API; the repository states them but does not execute
  /// them — the [SendMessage] use case owns the tool loop. A non-blank
  /// [systemPrompt] is sent as the leading system message of the request.
  Stream<domain.ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<domain.Message> history = const [],
    List<domain.ToolSpec> tools = const [],
    String? systemPrompt,
  });

  /// The active sessions for this repository's server URL, most recent
  /// first; a legacy session whose `serverUrl` is null counts as belonging
  /// to the current server.
  Future<List<domain.ChatSession>> getChatHistory();

  /// The session with [sessionId], regardless of which server it belongs
  /// to; null when unknown. Open-by-id must not use the filtered
  /// [ChatRepository.getChatHistory] or a foreign-server session could be
  /// mistaken for a new one and overwritten on first save.
  Future<domain.ChatSession?> getChatSession(String sessionId);

  Future<void> saveChatSession(domain.ChatSession session);

  Future<void> deleteChatSession(String sessionId);

  Future<void> clearChatHistory();

  /// The context window, in tokens, that the server has loaded for
  /// [modelName]; null when the model is unknown or not loaded. Transport
  /// failures throw.
  Future<int?> contextLength(String modelName);

  Future<void> selectModel(String modelName);

  Future<String?> getSelectedModel();
}
