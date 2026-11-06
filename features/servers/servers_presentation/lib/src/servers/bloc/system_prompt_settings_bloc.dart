import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:patch/patch.dart';
import 'package:servers_domain/servers_domain.dart';

import 'system_prompt_settings_event.dart';
import 'system_prompt_settings_state.dart';

/// Manages system prompt configuration for a server.
class SystemPromptSettingsBloc
    extends Bloc<SystemPromptSettingsEvent, SystemPromptSettingsState> {
  final String serverId;
  final GetSystemPromptConfiguration getConfiguration;
  final UpdateSystemPromptConfiguration updateConfiguration;

  SystemPromptSettingsBloc({
    required this.serverId,
    required this.getConfiguration,
    required this.updateConfiguration,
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
    emit(state.copyWith(isLoading: true, error: const Clear()));

    try {
      final configuration = await getConfiguration(serverId);
      emit(
        state.copyWith(
          isLoading: false,
          configuration: configuration,
          originalConfiguration: configuration,
          hasChanges: false,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoading: false,
          error: Value('Failed to load system prompt settings: $error'),
        ),
      );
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
    emit(
      state.copyWith(
        configuration: newConfig,
        hasChanges: newConfig != state.originalConfiguration,
        error: const Clear(),
      ),
    );
  }

  void _onModelPromptChanged(
    ModelPromptChanged event,
    Emitter<SystemPromptSettingsState> emit,
  ) {
    final prompt = event.prompt.trim();
    final newModelPrompts = Map<String, String>.from(
      state.configuration.modelPrompts,
    );
    if (prompt.isEmpty) {
      newModelPrompts.remove(event.modelName);
    } else {
      newModelPrompts[event.modelName] = prompt;
    }

    final newConfig = state.configuration.copyWith(
      modelPrompts: newModelPrompts,
    );
    emit(
      state.copyWith(
        configuration: newConfig,
        hasChanges: newConfig != state.originalConfiguration,
        error: const Clear(),
      ),
    );
  }

  Future<void> _onSaved(
    SystemPromptSettingsSaved event,
    Emitter<SystemPromptSettingsState> emit,
  ) async {
    if (!state.hasChanges) return;

    if (!state.configuration.isValid) {
      emit(
        state.copyWith(
          error: Value(
            'Prompt exceeds maximum length of '
            '${SystemPromptConfiguration.maxPromptLength} characters',
          ),
        ),
      );
      return;
    }

    emit(state.copyWith(isSaving: true, error: const Clear()));

    try {
      await updateConfiguration(serverId, state.configuration);

      emit(
        state.copyWith(
          isSaving: false,
          hasChanges: false,
          originalConfiguration: state.configuration,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isSaving: false,
          error: Value('Failed to save system prompt settings: $error'),
        ),
      );
    }
  }
}
