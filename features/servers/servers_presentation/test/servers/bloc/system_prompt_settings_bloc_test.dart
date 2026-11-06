import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:servers_presentation/servers_presentation.dart';

import '../../support/fake_server_repository.dart';

void main() {
  late FakeServerRepository repository;
  late SystemPromptSettingsBloc bloc;

  setUp(() {
    repository = FakeServerRepository();
    bloc = SystemPromptSettingsBloc(
      serverId: 'local',
      getConfiguration: GetSystemPromptConfiguration(repository),
      updateConfiguration: UpdateSystemPromptConfiguration(repository),
    );
    addTearDown(bloc.close);
  });

  Future<SystemPromptSettingsState> load() async {
    bloc.add(const SystemPromptSettingsLoaded());
    return bloc.stream.firstWhere((state) => !state.isLoading);
  }

  group('SystemPromptSettingsLoaded', () {
    test('loads the saved prompts', () async {
      final state = await load();

      expect(state.configuration, equals(const SystemPromptConfiguration()));
      expect(state.error, isNull);
    });

    test('reports an error when the prompts cannot be loaded', () async {
      repository.listError = Exception('storage unavailable');

      final state = await load();

      expect(state.error, contains('Failed to load system prompt settings'));
    });
  });

  group('prompt editing', () {
    test('tracks unsaved changes and clears them when reverted', () async {
      await load();

      bloc.add(const GlobalPromptChanged('Be brief.'));
      final edited = await bloc.stream.firstWhere((state) => state.hasChanges);
      expect(edited.configuration.globalPrompt, equals('Be brief.'));

      bloc.add(const GlobalPromptChanged(''));
      final reverted = await bloc.stream.firstWhere(
        (state) => !state.hasChanges,
      );
      expect(reverted.configuration.globalPrompt, isNull);
    });

    test('removes a model prompt when it is emptied', () async {
      await load();

      bloc.add(const ModelPromptChanged('llama3', 'Be formal.'));
      await bloc.stream.firstWhere((state) => state.hasChanges);
      bloc.add(const ModelPromptChanged('llama3', ''));
      final state = await bloc.stream.firstWhere((state) => !state.hasChanges);

      expect(state.configuration.modelPrompts, isEmpty);
    });

    test('trims the global prompt', () async {
      await load();

      bloc.add(const GlobalPromptChanged('  Be brief.\n'));
      final state = await bloc.stream.firstWhere((state) => state.hasChanges);

      expect(state.configuration.globalPrompt, equals('Be brief.'));
    });

    test('treats a whitespace-only global prompt as cleared', () async {
      await load();
      bloc.add(const GlobalPromptChanged('Be brief.'));
      await bloc.stream.firstWhere((state) => state.hasChanges);

      bloc.add(const GlobalPromptChanged('   \n '));
      final state = await bloc.stream.firstWhere((state) => !state.hasChanges);

      expect(state.configuration.globalPrompt, isNull);
    });

    test('trims a model prompt and removes a whitespace-only one', () async {
      await load();

      bloc.add(const ModelPromptChanged('llama3', '  Be formal. '));
      final trimmed = await bloc.stream.firstWhere((state) => state.hasChanges);
      expect(trimmed.configuration.modelPrompts, equals({'llama3': 'Be formal.'}));

      bloc.add(const ModelPromptChanged('llama3', ' \t '));
      final removed = await bloc.stream.firstWhere((state) => !state.hasChanges);
      expect(removed.configuration.modelPrompts, isEmpty);
    });
  });

  group('SystemPromptSettingsSaved', () {
    test('persists the configuration and clears unsaved changes', () async {
      await load();
      bloc.add(const GlobalPromptChanged('Be brief.'));
      await bloc.stream.firstWhere((state) => state.hasChanges);

      bloc.add(const SystemPromptSettingsSaved());
      final saved = await bloc.stream.firstWhere(
        (state) => !state.isSaving && !state.hasChanges,
      );

      expect(saved.originalConfiguration.globalPrompt, equals('Be brief.'));
      expect(
        repository.servers.firstWhere((s) => s.id == 'local').prompts,
        equals(saved.configuration),
      );
    });

    test('rejects a prompt over the length limit', () async {
      await load();
      final tooLong = 'x' * (SystemPromptConfiguration.maxPromptLength + 1);
      bloc.add(GlobalPromptChanged(tooLong));
      await bloc.stream.firstWhere((state) => state.hasChanges);

      bloc.add(const SystemPromptSettingsSaved());
      final rejected = await bloc.stream.firstWhere(
        (state) => state.error != null,
      );

      expect(rejected.error, contains('maximum length'));
      expect(
        repository.servers.firstWhere((s) => s.id == 'local').prompts,
        equals(const SystemPromptConfiguration()),
      );
    });
  });
}
