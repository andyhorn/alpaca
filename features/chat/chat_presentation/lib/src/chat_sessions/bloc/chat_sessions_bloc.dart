import 'package:chat_domain/chat_domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:patch/patch.dart';

import '../../describe_ollama_error.dart';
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
      emit(
        state.copyWith(
          isLoading: false,
          error: Value(describeOllamaError(error)),
        ),
      );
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
          error: Value(describeOllamaError(error)),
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
}
