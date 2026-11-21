/// Events accepted by [ChatBloc].
sealed class ChatEvent {
  const ChatEvent();
}

/// Events that write the session to storage.
///
/// [ChatBloc] runs them one at a time, in arrival order: storage
/// read-modify-writes the whole session list, so a save and a delete running
/// at the same time lose writes.
sealed class ChatPersistingEvent extends ChatEvent {
  const ChatPersistingEvent();
}

/// Loads the available models and restores the session's conversation and
/// model.
class ChatStarted extends ChatEvent {
  const ChatStarted();
}

/// Sends [text] to the selected model.
class ChatMessageSubmitted extends ChatPersistingEvent {
  const ChatMessageSubmitted(this.text);

  final String text;
}

/// Stops the reply in flight, keeping what has streamed so far.
///
/// Not a [ChatPersistingEvent]: it must run while the send it stops is still
/// holding the write queue.
class ChatStopped extends ChatEvent {
  const ChatStopped();
}

/// Selects [modelName] for the conversation and persists the choice.
class ChatModelSelected extends ChatPersistingEvent {
  const ChatModelSelected(this.modelName);

  final String modelName;
}

/// Empties the conversation and deletes its stored record; the next message
/// re-creates it under the same id.
class ChatCleared extends ChatPersistingEvent {
  const ChatCleared();
}

/// Restores the conversation emptied by the last [ChatCleared] and saves it
/// again.
class ChatClearUndone extends ChatPersistingEvent {
  const ChatClearUndone();
}

/// Sets the conversation title to [title].
class ChatRenamed extends ChatPersistingEvent {
  const ChatRenamed(this.title);

  /// The new title; it is trimmed and truncated like an automatic title.
  final String title;
}

/// Dismisses the model-fallback note banner.
class ChatModelFallbackNoteDismissed extends ChatEvent {
  const ChatModelFallbackNoteDismissed();
}

/// Dismisses the current error banner.
class ChatErrorDismissed extends ChatEvent {
  const ChatErrorDismissed();
}
