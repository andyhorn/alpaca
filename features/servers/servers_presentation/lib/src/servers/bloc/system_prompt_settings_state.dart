import 'package:equatable/equatable.dart';
import 'package:servers_domain/servers_domain.dart';

/// State for [SystemPromptSettingsBloc].
class SystemPromptSettingsState extends Equatable {
  const SystemPromptSettingsState({
    this.isLoading = false,
    this.isSaving = false,
    this.error,
    this.configuration = const SystemPromptConfiguration(),
    this.originalConfiguration = const SystemPromptConfiguration(),
    this.availableModels = const [],
    this.hasChanges = false,
  });

  /// Whether the configuration is being loaded.
  final bool isLoading;

  /// Whether the configuration is being saved.
  final bool isSaving;

  /// Error message, if any.
  final String? error;

  /// The current system prompt configuration.
  final SystemPromptConfiguration configuration;

  /// The original system prompt configuration (for detecting changes).
  final SystemPromptConfiguration originalConfiguration;

  /// List of available models on the server.
  final List<String> availableModels;

  /// Whether there are unsaved changes.
  final bool hasChanges;

  SystemPromptSettingsState copyWith({
    bool? isLoading,
    bool? isSaving,
    String? error,
    SystemPromptConfiguration? configuration,
    SystemPromptConfiguration? originalConfiguration,
    List<String>? availableModels,
    bool? hasChanges,
  }) {
    return SystemPromptSettingsState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: error,
      configuration: configuration ?? this.configuration,
      originalConfiguration: originalConfiguration ?? this.originalConfiguration,
      availableModels: availableModels ?? this.availableModels,
      hasChanges: hasChanges ?? this.hasChanges,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        isSaving,
        error,
        configuration,
        originalConfiguration,
        availableModels,
        hasChanges,
      ];
}
