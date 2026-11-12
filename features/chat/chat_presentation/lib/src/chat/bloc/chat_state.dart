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
    this.title = 'New chat',
    this.error,
    this.modelFallbackNote,
    this.clearedCount = 0,
    this.serverUrl,
    this.createdAt,
  });

  /// Models available on the connected server.
  final List<OllamaModel> models;

  /// The model used for the next message, when one is available.
  final String? selectedModel;

  /// The conversation so far, oldest first.
  final List<Message> messages;

  /// The conversation's title, derived from the first user message.
  final String title;

  /// The user-facing error message, when [status] is
  /// [ChatConversationStatus.error].
  final String? error;

  /// A one-line note that the conversation's stored model was unavailable
  /// and another model is being used instead.
  final String? modelFallbackNote;

  /// How many times the conversation has been cleared; each increment is one
  /// clear for the view to confirm.
  final int clearedCount;

  /// The server the stored conversation was held on; null for a conversation
  /// that has not been stored yet.
  final String? serverUrl;

  /// When the conversation was created, once the session has started.
  final DateTime? createdAt;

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

  /// Whether the conversation can be renamed: it is neither starting nor
  /// streaming a reply.
  bool get canRename => !isStarting && !isSending;

  /// Whether there is anything to clear and no reply is streaming; a failed
  /// reply can be cleared.
  bool get canClear => !isStarting && !isSending && messages.isNotEmpty;

  /// Whether the conversation's details can be shown: the session has loaded.
  bool get canStatus => !isStarting;

  ChatState copyWith({
    ChatConversationStatus? status,
    List<OllamaModel>? models,
    Patch<String?> selectedModel = const Unchanged(),
    List<Message>? messages,
    String? title,
    Patch<String?> error = const Unchanged(),
    Patch<String?> modelFallbackNote = const Unchanged(),
    int? clearedCount,
    Patch<String?> serverUrl = const Unchanged(),
    DateTime? createdAt,
  }) {
    return ChatState(
      status: status ?? this.status,
      models: models ?? this.models,
      selectedModel: selectedModel.resolve(this.selectedModel),
      messages: messages ?? this.messages,
      title: title ?? this.title,
      error: error.resolve(this.error),
      modelFallbackNote: modelFallbackNote.resolve(this.modelFallbackNote),
      clearedCount: clearedCount ?? this.clearedCount,
      serverUrl: serverUrl.resolve(this.serverUrl),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
