import 'package:chat_domain/chat_domain.dart' as domain;

/// The wire-level half of the chat repository: lists models and streams a
/// reply from one kind of server.
abstract interface class ChatBackend {
  /// The models the server offers for chat.
  Future<List<domain.OllamaModel>> listModels();

  /// Sends [message] to [modelName] and streams the assistant response, with
  /// the semantics of [domain.ChatRepository.sendMessage].
  Stream<domain.ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<domain.Message> history = const [],
    List<domain.ToolSpec> tools = const [],
    String? systemPrompt,
  });
}
