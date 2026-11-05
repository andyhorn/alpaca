import 'package:chat_domain/chat_domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:patch/patch.dart';
import 'package:uuid/uuid.dart';

import 'chat_event.dart';
import 'chat_state.dart';

/// Owns the chat conversation: model loading and selection, sending messages,
/// consuming the streamed response, and cancelling in-flight work.
class ChatBloc extends Bloc<ChatEvent, ChatState> {
  ChatBloc({
    required this.listModels,
    required this.sendMessage,
    required this.selectModel,
    required this.getSelectedModel,
  }) : super(const ChatState()) {
    on<ChatStarted>(_onStarted);
    on<ChatMessageSubmitted>(_onSubmitted);
    on<ChatModelSelected>(_onModelSelected);
    on<ChatCleared>(_onCleared);
    on<ChatErrorDismissed>(_onErrorDismissed);
  }

  final ListModels listModels;
  final SendMessage sendMessage;
  final SelectModel selectModel;
  final GetSelectedModel getSelectedModel;

  final String _sessionId = const Uuid().v4();

  Future<void> _onStarted(ChatStarted event, Emitter<ChatState> emit) async {
    emit(
      state.copyWith(
        status: ChatConversationStatus.starting,
        error: const Value(null),
      ),
    );
    try {
      final models = await listModels();
      final stored = await getSelectedModel();
      emit(
        state.copyWith(
          status: ChatConversationStatus.ready,
          models: models,
          selectedModel: Value(_resolveSelection(models, stored)),
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: ChatConversationStatus.error,
          error: Value(_describe(error)),
        ),
      );
    }
  }

  Future<void> _onSubmitted(
    ChatMessageSubmitted event,
    Emitter<ChatState> emit,
  ) async {
    final text = event.text.trim();
    final model = state.selectedModel;
    if (text.isEmpty || model == null || state.isSending) return;

    // Empty assistant placeholders (a response that failed before its first
    // chunk) are dropped so the model is not sent blank turns.
    final history = state.messages
        .where((message) => message.content.isNotEmpty)
        .toList();
    emit(
      state.copyWith(
        status: ChatConversationStatus.sending,
        messages: [
          ...history,
          Message(role: Role.user, content: text),
          Message(role: Role.assistant, content: ''),
        ],
        error: const Value(null),
      ),
    );

    await emit.forEach<ChatUpdate>(
      sendMessage(
        SendMessageRequest(
          sessionId: _sessionId,
          message: text,
          modelName: model,
          history: history,
        ),
      ),
      onData: _applyUpdate,
      onError: (error, stackTrace) => state.copyWith(
        status: ChatConversationStatus.error,
        error: Value(_describe(error)),
      ),
    );
    if (state.status == ChatConversationStatus.sending) {
      emit(state.copyWith(status: ChatConversationStatus.ready));
    }
  }

  ChatState _applyUpdate(ChatUpdate update) {
    if (update.isError) {
      return state.copyWith(
        status: ChatConversationStatus.error,
        error: Value(update.error ?? 'The server returned an error.'),
      );
    }
    if (update.isComplete) {
      return state.copyWith(status: ChatConversationStatus.ready);
    }
    final chunk = update.content;
    if (chunk == null || chunk.isEmpty) return state;

    final messages = List<Message>.of(state.messages);
    if (messages.isEmpty || messages.last.role != Role.assistant) {
      messages.add(Message(role: Role.assistant, content: chunk));
    } else {
      final last = messages.last;
      messages[messages.length - 1] = last.copyWith(
        content: last.content + chunk,
      );
    }
    return state.copyWith(messages: messages);
  }

  Future<void> _onModelSelected(
    ChatModelSelected event,
    Emitter<ChatState> emit,
  ) async {
    emit(state.copyWith(selectedModel: Value(event.modelName)));
    try {
      await selectModel(event.modelName);
    } catch (error) {
      emit(state.copyWith(error: Value(_describe(error))));
    }
  }

  void _onCleared(ChatCleared event, Emitter<ChatState> emit) {
    emit(
      state.copyWith(
        status: ChatConversationStatus.ready,
        messages: const [],
        error: const Value(null),
      ),
    );
  }

  void _onErrorDismissed(ChatErrorDismissed event, Emitter<ChatState> emit) {
    emit(
      state.copyWith(
        status: ChatConversationStatus.ready,
        error: const Value(null),
      ),
    );
  }

  /// Prefers the stored model when the server still reports it; otherwise
  /// falls back to the first available model.
  static String? _resolveSelection(List<OllamaModel> models, String? stored) {
    if (models.isEmpty) return null;
    if (stored != null && models.any((model) => model.name == stored)) {
      return stored;
    }
    return models.first.name;
  }

  static String _describe(Object error) {
    final message = error.toString().trim();
    return message.isEmpty ? 'Something went wrong.' : message;
  }
}
