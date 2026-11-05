/// Events accepted by [ChatSessionsBloc].
sealed class ChatSessionsEvent {
  const ChatSessionsEvent();
}

/// Loads (or reloads) the stored chat sessions.
class ChatSessionsLoadRequested extends ChatSessionsEvent {
  const ChatSessionsLoadRequested();
}

/// Deletes the confirmed session (the dialog already asked).
class ChatSessionDeleteConfirmed extends ChatSessionsEvent {
  const ChatSessionDeleteConfirmed(this.sessionId);

  final String sessionId;
}

/// Dismisses the current error banner.
class ChatSessionsErrorDismissed extends ChatSessionsEvent {
  const ChatSessionsErrorDismissed();
}
