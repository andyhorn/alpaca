/// Events for [SystemPromptSettingsBloc].
sealed class SystemPromptSettingsEvent {
  const SystemPromptSettingsEvent();
}

/// Loads the system prompt configuration for the server.
class SystemPromptSettingsLoaded extends SystemPromptSettingsEvent {
  const SystemPromptSettingsLoaded();
}

/// Updates the global system prompt.
class GlobalPromptChanged extends SystemPromptSettingsEvent {
  const GlobalPromptChanged(this.prompt);

  /// The new prompt text; trimmed by the bloc, and a blank value clears it.
  final String prompt;
}

/// Updates the system prompt for a specific model.
class ModelPromptChanged extends SystemPromptSettingsEvent {
  const ModelPromptChanged(this.modelName, this.prompt);

  /// The model the prompt applies to.
  final String modelName;

  /// The new prompt text; trimmed by the bloc, and a blank value removes it.
  final String prompt;
}

/// Saves the current system prompt configuration.
class SystemPromptSettingsSaved extends SystemPromptSettingsEvent {
  const SystemPromptSettingsSaved();
}
