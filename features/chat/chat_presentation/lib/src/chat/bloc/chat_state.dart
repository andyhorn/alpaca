import 'package:chat_domain/chat_domain.dart';
import 'package:patch/patch.dart';

/// Where the chat screen is in its lifecycle.
enum ChatConversationStatus {
  /// Models are being loaded from the server.
  starting,

  /// The conversation is idle and ready for input.
  ready,

  /// A response is streaming in.
  sending,

  /// The last operation failed; [ChatState.error] carries the message.
  error,
}

/// Immutable state rendered by `ChatView`.
class ChatState {
  const ChatState({
    this.status = ChatConversationStatus.starting,
    this.models = const [],
    this.selectedModel,
    this.messages = const [],
    this.error,
  });

  /// Models available on the connected server.
  final List<OllamaModel> models;

  /// The model used for the next message, when one is available.
  final String? selectedModel;

  /// The conversation so far, oldest first.
  final List<Message> messages;

  /// The user-facing error message, when [status] is
  /// [ChatConversationStatus.error].
  final String? error;

  final ChatConversationStatus status;

  bool get isStarting => status == ChatConversationStatus.starting;

  bool get isSending => status == ChatConversationStatus.sending;

  bool get hasModels => models.isNotEmpty;

  /// Whether the input can send: a model is selected and no response is in
  /// flight.
  bool get canSend =>
      selectedModel != null &&
      status != ChatConversationStatus.starting &&
      status != ChatConversationStatus.sending;

  ChatState copyWith({
    ChatConversationStatus? status,
    List<OllamaModel>? models,
    Patch<String?> selectedModel = const Unchanged(),
    List<Message>? messages,
    Patch<String?> error = const Unchanged(),
  }) {
    return ChatState(
      status: status ?? this.status,
      models: models ?? this.models,
      selectedModel: selectedModel.resolve(this.selectedModel),
      messages: messages ?? this.messages,
      error: error.resolve(this.error),
    );
  }
}
