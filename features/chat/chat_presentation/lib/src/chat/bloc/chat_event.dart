/// Events accepted by [ChatBloc].
sealed class ChatEvent {
  const ChatEvent();
}

/// Loads the available models and restores the session's conversation and
/// model.
class ChatStarted extends ChatEvent {
  const ChatStarted();
}

/// Sends [text] to the selected model.
class ChatMessageSubmitted extends ChatEvent {
  const ChatMessageSubmitted(this.text);

  final String text;
}

/// Selects [modelName] for the conversation and persists the choice.
class ChatModelSelected extends ChatEvent {
  const ChatModelSelected(this.modelName);

  final String modelName;
}

/// Dismisses the model-fallback note banner.
class ChatModelFallbackNoteDismissed extends ChatEvent {
  const ChatModelFallbackNoteDismissed();
}

/// Dismisses the current error banner.
class ChatErrorDismissed extends ChatEvent {
  const ChatErrorDismissed();
}
