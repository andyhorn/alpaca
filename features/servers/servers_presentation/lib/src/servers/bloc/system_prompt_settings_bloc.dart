import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:patch/patch.dart';
import 'package:servers_domain/servers_domain.dart';

import 'system_prompt_settings_event.dart';
import 'system_prompt_settings_state.dart';

/// Manages system prompt configuration for a server.
class SystemPromptSettingsBloc extends Bloc<
    SystemPromptSettingsEvent, SystemPromptSettingsState> {
  final String serverId;
  final GetSystemPromptConfiguration getConfiguration;
  final UpdateSystemPromptConfiguration updateConfiguration;
  final ListServerModelNames listModelNames;

  SystemPromptSettingsBloc({
    required this.serverId,
    required this.getConfiguration,
    required this.updateConfiguration,
    required this.listModelNames,
  }) : super(const SystemPromptSettingsState()) {
    on<SystemPromptSettingsLoaded>(_onLoaded);
    on<GlobalPromptChanged>(_onGlobalPromptChanged);
    on<ModelPromptChanged>(_onModelPromptChanged);
    on<SystemPromptSettingsSaved>(_onSaved);
  }

  Future<void> _onLoaded(
    SystemPromptSettingsLoaded event,
    Emitter<SystemPromptSettingsState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: null));

    try {
      final configuration = await getConfiguration(serverId);

      emit(state.copyWith(
        configuration: configuration,
        originalConfiguration: configuration,
        hasChanges: false,
      ));

      try {
        final models = await listModelNames(serverId);
        emit(state.copyWith(isLoading: false, availableModels: models));
      } catch (error) {
        emit(state.copyWith(
          isLoading: false,
          error: 'Failed to load models: $error',
        ));
      }
    } catch (error) {
      emit(state.copyWith(
        isLoading: false,
        error: 'Failed to load system prompt settings: ${error.toString()}',
      ));
    }
  }

  void _onGlobalPromptChanged(
    GlobalPromptChanged event,
    Emitter<SystemPromptSettingsState> emit,
  ) {
    final prompt = event.prompt.trim();
    final newConfig = state.configuration.copyWith(
      globalPrompt: Value(prompt.isEmpty ? null : prompt),
    );
    emit(state.copyWith(
      configuration: newConfig,
      hasChanges: newConfig != state.originalConfiguration,
      error: null,
    ));
  }

  void _onModelPromptChanged(
    ModelPromptChanged event,
    Emitter<SystemPromptSettingsState> emit,
  ) {
    final prompt = event.prompt.trim();
    final newModelPrompts = Map<String, String>.from(state.configuration.modelPrompts);
    if (prompt.isEmpty) {
      newModelPrompts.remove(event.modelName);
    } else {
      newModelPrompts[event.modelName] = prompt;
    }

    final newConfig = state.configuration.copyWith(
      modelPrompts: newModelPrompts,
    );
    emit(state.copyWith(
      configuration: newConfig,
      hasChanges: newConfig != state.originalConfiguration,
      error: null,
    ));
  }

  Future<void> _onSaved(
    SystemPromptSettingsSaved event,
    Emitter<SystemPromptSettingsState> emit,
  ) async {
    if (!state.hasChanges) return;

    // Validate before saving
    if (!state.configuration.isValid) {
      emit(state.copyWith(
        error: 'Prompt exceeds maximum length of ${SystemPromptConfiguration.maxPromptLength} characters',
      ));
      return;
    }

    emit(state.copyWith(isSaving: true, error: null));

    try {
      await updateConfiguration(serverId, state.configuration);

      emit(state.copyWith(
        isSaving: false,
        hasChanges: false,
        originalConfiguration: state.configuration,
      ));
    } catch (error) {
      emit(state.copyWith(
        isSaving: false,
        error: 'Failed to save system prompt settings: ${error.toString()}',
      ));
    }
  }
}
