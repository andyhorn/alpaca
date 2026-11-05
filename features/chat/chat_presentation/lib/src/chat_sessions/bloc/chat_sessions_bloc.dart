import 'dart:async';

import 'package:chat_domain/chat_domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ollama_client/ollama_client.dart';
import 'package:patch/patch.dart';

import 'chat_sessions_event.dart';
import 'chat_sessions_state.dart';

/// Owns the chat sessions list: loading the stored conversations and
/// deleting one after confirmation.
class ChatSessionsBloc extends Bloc<ChatSessionsEvent, ChatSessionsState> {
  ChatSessionsBloc({
    required this.getChatHistory,
    required this.deleteChatSession,
  }) : super(const ChatSessionsState()) {
    on<ChatSessionsLoadRequested>(_onLoadRequested);
    on<ChatSessionDeleteConfirmed>(_onDeleteConfirmed);
    on<ChatSessionsErrorDismissed>(_onErrorDismissed);
  }

  final GetChatHistory getChatHistory;
  final DeleteChatSession deleteChatSession;

  Future<void> _onLoadRequested(
    ChatSessionsLoadRequested event,
    Emitter<ChatSessionsState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: const Value(null)));
    try {
      final sessions = await getChatHistory();
      emit(state.copyWith(isLoading: false, sessions: sessions));
    } catch (error) {
      emit(state.copyWith(isLoading: false, error: Value(_describe(error))));
    }
  }

  Future<void> _onDeleteConfirmed(
    ChatSessionDeleteConfirmed event,
    Emitter<ChatSessionsState> emit,
  ) async {
    final id = event.sessionId;
    emit(state.copyWith(deletingId: Value(id), error: const Value(null)));
    try {
      await deleteChatSession(id);
      emit(
        state.copyWith(
          deletingId: const Value(null),
          sessions: [
            for (final session in state.sessions)
              if (session.id != id) session,
          ],
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          deletingId: const Value(null),
          error: Value(_describe(error)),
        ),
      );
    }
  }

  void _onErrorDismissed(
    ChatSessionsErrorDismissed event,
    Emitter<ChatSessionsState> emit,
  ) {
    emit(state.copyWith(error: const Value(null)));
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
