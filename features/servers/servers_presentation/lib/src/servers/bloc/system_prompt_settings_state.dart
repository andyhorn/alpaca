import 'package:equatable/equatable.dart';
import 'package:patch/patch.dart';
import 'package:servers_domain/servers_domain.dart';

/// State for [SystemPromptSettingsBloc].
class SystemPromptSettingsState extends Equatable {
  const SystemPromptSettingsState({
    this.isLoading = false,
    this.isSaving = false,
    this.error,
    this.configuration = const SystemPromptConfiguration(),
    this.originalConfiguration = const SystemPromptConfiguration(),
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

  /// Whether there are unsaved changes.
  final bool hasChanges;

  /// Returns a copy with the given fields replaced.
  ///
  /// [error] is a [Patch] because it is nullable: pass `Value(message)` to
  /// set it and `Clear()` to remove it; leaving it out keeps the current value.
  SystemPromptSettingsState copyWith({
    bool? isLoading,
    bool? isSaving,
    Patch<String?> error = const Unchanged(),
    SystemPromptConfiguration? configuration,
    SystemPromptConfiguration? originalConfiguration,
    bool? hasChanges,
  }) {
    return SystemPromptSettingsState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: error.resolve(this.error),
      configuration: configuration ?? this.configuration,
      originalConfiguration:
          originalConfiguration ?? this.originalConfiguration,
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
    hasChanges,
  ];
}
