import 'dart:async';

import 'package:chat_domain/chat_domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ollama_client/ollama_client.dart';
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
    required this.saveSession,
    required this.loadSessions,
    required this.deleteSession,
    this.tools = const [],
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
  final SaveChatSession saveSession;
  final GetChatHistory loadSessions;
  final DeleteChatSession deleteSession;

  /// Tools the model may call during a message turn; empty disables the tool
  /// loop.
  final List<ChatTool> tools;

  /// The id and title of the persisted session; adopted from storage on
  /// restore, minted fresh when the conversation is cleared.
  String _sessionId = const Uuid().v4();
  String _title = 'Chat';
  DateTime _sessionCreatedAt = DateTime.now();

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

      // Restore the last conversation (best effort): a corrupt or unavailable
      // store must not block a fresh chat.
      var messages = state.messages;
      try {
        final restorable = (await loadSessions())
            .where((session) => session.messages.isNotEmpty)
            .toList();
        if (restorable.isNotEmpty) {
          final latest = restorable.reduce(
            (a, b) => (a.updatedAt ?? a.createdAt)
                    .isAfter(b.updatedAt ?? b.createdAt)
                ? a
                : b,
          );
          _sessionId = latest.id;
          _title = latest.title;
          _sessionCreatedAt = latest.createdAt;
          messages = latest.messages;
        }
      } catch (_) {
        // Storage unavailable or unreadable: start empty instead.
      }

      emit(
        state.copyWith(
          status: ChatConversationStatus.ready,
          models: models,
          selectedModel: Value(_resolveSelection(models, stored)),
          messages: messages,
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
    if (_title == 'Chat' && text.isNotEmpty) {
      _title = text.length <= 60 ? text : '${text.substring(0, 60)}…';
    }

    // Empty assistant placeholders (a response that failed before its first
    // chunk) are dropped so the model is not sent blank turns; tool-call
    // carriers keep their payloads so the next turn keeps the context.
    final history = state.messages
        .where(
          (message) =>
              message.content.isNotEmpty ||
              (message.toolCalls?.isNotEmpty ?? false),
        )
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
          tools: tools,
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
    await _persist();
  }

  /// Saves the current transcript, dropping empty assistant placeholders.
  ///
  /// Best-effort by design (D4): a persistence failure must not disturb the
  /// conversation that is already on screen.
  Future<void> _persist() async {
    final messages = [
      for (final message in state.messages)
        if (!_isEmptyPlaceholder(message)) message,
    ];
    if (messages.isEmpty) return;
    try {
      await saveSession(
        ChatSession(
          id: _sessionId,
          model: state.selectedModel ?? '',
          title: _title,
          messages: messages,
          createdAt: _sessionCreatedAt,
          updatedAt: DateTime.now(),
        ),
      );
    } catch (_) {
      // The conversation stays live in memory even if storage fails.
    }
  }

  static bool _isEmptyPlaceholder(Message message) {
    final hasToolCalls = message.toolCalls?.isNotEmpty ?? false;
    final hasThinking = message.thinking?.isNotEmpty ?? false;
    return message.content.isEmpty && !hasToolCalls && !hasThinking;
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
    if (update.type == ChatUpdateType.tool) {
      return _applyToolUpdate(update);
    }
    final chunk = update.content;
    final thinking = update.thinking;
    if ((chunk == null || chunk.isEmpty) &&
        (thinking == null || thinking.isEmpty)) {
      return state;
    }

    final messages = List<Message>.of(state.messages);
    if (messages.isEmpty || messages.last.role != Role.assistant) {
      messages.add(
        Message(
          role: Role.assistant,
          content: chunk ?? '',
          thinking: thinking,
        ),
      );
    } else {
      final last = messages.last;
      messages[messages.length - 1] = last.copyWith(
        content: chunk == null || chunk.isEmpty
            ? last.content
            : last.content + chunk,
        thinking: thinking == null || thinking.isEmpty
            ? const Unchanged()
            : Value((last.thinking ?? '') + thinking),
      );
    }
    return state.copyWith(messages: messages);
  }

  /// Folds an executed tool call into the transcript: the call onto the
  /// assistant turn that issued it, the result as a following tool message.
  ChatState _applyToolUpdate(ChatUpdate update) {
    final callId = update.toolCallId;
    final name = update.toolName;
    if (callId == null || name == null) return state;

    final call = ToolCall(
      id: callId,
      name: name,
      arguments: update.toolArguments ?? '',
    );
    final messages = List<Message>.of(state.messages);
    if (messages.isNotEmpty && messages.last.role == Role.assistant) {
      final last = messages.last;
      messages[messages.length - 1] = last.copyWith(
        toolCalls: Value([...?last.toolCalls, call]),
      );
    } else {
      messages.add(
        Message(role: Role.assistant, content: '', toolCalls: [call]),
      );
    }
    if (update.toolResult case final result?) {
      messages.add(
        Message(
          role: Role.tool,
          content: result,
          toolResults: [
            ToolResult(
              toolCallId: callId,
              content: result,
              success: update.toolSuccess ?? true,
            ),
          ],
        ),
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

  Future<void> _onCleared(ChatCleared event, Emitter<ChatState> emit) async {
    try {
      await deleteSession(_sessionId);
    } catch (_) {
      // Best effort; the visible conversation is cleared regardless.
    }
    _sessionId = const Uuid().v4();
    _title = 'Chat';
    _sessionCreatedAt = DateTime.now();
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

  /// Maps failures to what the user should do about them. Server-provided
  /// API errors are shown as-is: they are usually actionable ("model 'x' not
  /// found, try pulling it first").
  static String _describe(Object error) {
    if (error is OllamaNetworkException) {
      return 'Could not reach the Ollama server. Check that it is running '
          'and that the server URL in settings is correct.';
    }
    if (error is OllamaApiException) {
      final detail = error.message.trim();
      return detail.isNotEmpty ? detail : 'The server returned an error.';
    }
    if (error is TimeoutException) {
      return 'The server took too long to respond.';
    }
    final message = error.toString().trim();
    return message.isEmpty ? 'Something went wrong.' : message;
  }
}
