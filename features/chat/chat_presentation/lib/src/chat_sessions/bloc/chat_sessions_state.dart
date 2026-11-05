import 'package:chat_domain/chat_domain.dart';
import 'package:patch/patch.dart';

/// Immutable state rendered by `ChatSessionsView`.
class ChatSessionsState {
  /// Starts in the loading state: the screen dispatches
  /// `ChatSessionsLoadRequested` as soon as the bloc is created, so the first
  /// frame shows a spinner instead of an empty list.
  const ChatSessionsState({
    this.isLoading = true,
    this.error,
    this.sessions = const [],
    this.deletingId,
  });

  /// Whether a list load is in flight.
  final bool isLoading;

  /// The user-facing error message, when the last operation failed.
  final String? error;

  /// The stored chat sessions, most recent first.
  final List<ChatSession> sessions;

  /// The session being deleted, while a confirmed delete is in flight.
  final String? deletingId;

  ChatSessionsState copyWith({
    bool? isLoading,
    Patch<String?> error = const Unchanged(),
    List<ChatSession>? sessions,
    Patch<String?> deletingId = const Unchanged(),
  }) {
    return ChatSessionsState(
      isLoading: isLoading ?? this.isLoading,
      error: error.resolve(this.error),
      sessions: sessions ?? this.sessions,
      deletingId: deletingId.resolve(this.deletingId),
    );
  }
}
