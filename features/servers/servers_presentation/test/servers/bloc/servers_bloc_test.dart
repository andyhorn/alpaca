import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:servers_presentation/servers_presentation.dart';

import '../../support/fake_server_repository.dart';

void main() {
  late FakeServerRepository repository;
  late ServersBloc bloc;

  setUp(() {
    repository = FakeServerRepository();
    bloc = ServersBloc(
      listServers: ListServers(repository),
      addServer: AddServer(repository),
      updateServer: UpdateServer(repository),
      deleteServer: DeleteServer(repository),
      getActiveServer: GetActiveServer(repository),
      setActiveServer: SetActiveServer(repository),
      testServerConnection: TestServerConnection(repository),
    );
    addTearDown(bloc.close);
  });

  /// Loads and waits until every profile has a finished status.
  Future<void> load() async {
    bloc.add(const ServersLoadRequested());
    await bloc.stream.firstWhere(
      (state) =>
          !state.isLoading &&
          state.servers.isNotEmpty &&
          state.statuses.values.every((status) => !status.isChecking),
    );
  }

  group('ServersLoadRequested', () {
    test('loads profiles, active id, and tests every connection', () async {
      await load();

      final state = bloc.state;
      expect(state.servers.map((server) => server.id), ['local', 'lan']);
      expect(state.activeId, 'local');
      expect(state.isLoading, isFalse);
      expect(state.error, isNull);
      expect(
        state.statuses.values.map((status) => status.test?.version),
        ['0.40.11', '0.40.11'],
      );
      expect(repository.testedUrls, hasLength(2));
    });

    test('surfaces connection failures as statuses, not errors', () async {
      repository.testResultsByURL['http://192.168.1.10:11434'] =
          ConnectionTest.failure(
            'Failed to reach Ollama server at http://192.168.1.10:11434',
          );
      await load();

      final state = bloc.state;
      expect(state.error, isNull);
      final lan = state.statuses['lan'];
      expect(lan?.test?.reachable, isFalse);
      expect(lan?.test?.error, contains('Failed to reach'));
      expect(state.statuses['local']?.test?.reachable, isTrue);
    });

    test('records a load failure in the error field', () async {
      repository.listError = StateError('prefs unavailable');
      bloc.add(const ServersLoadRequested());
      await bloc.stream.firstWhere((state) => !state.isLoading);

      expect(bloc.state.error, contains('prefs unavailable'));
      expect(bloc.state.servers, isEmpty);
    });
  });

  group('ServerTestRequested', () {
    test('retests a single profile and clears testingId', () async {
      await load();
      repository.testedUrls.clear();

      bloc.add(const ServerTestRequested('lan'));
      await bloc.stream.firstWhere((state) => state.testingId == 'lan');
      await bloc.stream.firstWhere((state) => state.testingId == null);

      expect(repository.testedUrls, ['http://192.168.1.10:11434']);
    });

    test('ignores unknown ids', () async {
      await load();
      repository.testedUrls.clear();

      bloc.add(const ServerTestRequested('nope'));
      await Future<void>.delayed(Duration.zero);

      expect(repository.testedUrls, isEmpty);
    });
  });

  group('ServerSubmitted', () {
    test('adds a new profile and tests its connection', () async {
      await load();
      repository.testedUrls.clear();

      bloc.add(
        const ServerSubmitted(name: 'New box', url: 'http://newbox:11434'),
      );
      await bloc.stream.firstWhere(
        (state) =>
            !state.isSaving &&
            state.servers.any((server) => server.id == 'new-3'),
      );

      final state = bloc.state;
      expect(state.servers, hasLength(3));
      expect(state.servers.last.name, 'New box');
      expect(repository.testedUrls, ['http://newbox:11434']);
      expect(state.statuses['new-3']?.test?.reachable, isTrue);
    });

    test('updates name and url in place, re-testing the new url', () async {
      await load();
      repository.testedUrls.clear();

      bloc.add(
        const ServerSubmitted(
          id: 'lan',
          name: 'Renamed',
          url: 'http://10.0.0.5:11434',
        ),
      );
      await bloc.stream.firstWhere(
        (state) => !state.isSaving && state.servers.length == 2,
      );

      final lan = bloc.state.servers.firstWhere((server) => server.id == 'lan');
      expect(lan.name, 'Renamed');
      expect(lan.url, 'http://10.0.0.5:11434');
      expect(lan.addedAt, DateTime.utc(2026, 11, 5)); // preserved
      expect(repository.testedUrls, ['http://10.0.0.5:11434']);
    });

    test('records submission failures and stays reusable', () async {
      await load();
      repository.addError = StateError('disk full');

      bloc.add(
        const ServerSubmitted(name: 'X', url: 'http://x:11434'),
      );
      await bloc.stream.firstWhere((state) => !state.isSaving);

      expect(bloc.state.error, contains('disk full'));
      expect(bloc.state.servers, hasLength(2));

      // A later, valid submission still works.
      repository.addError = null;
      bloc.add(
        const ServerSubmitted(name: 'Retry', url: 'http://retry:11434'),
      );
      await bloc.stream.firstWhere(
        (state) => state.servers.any((server) => server.id == 'new-3'),
      );
      expect(bloc.state.servers, hasLength(3));
    });
  });

  group('ServerDeleteConfirmed', () {
    test('removes the profile and its status', () async {
      await load();

      bloc.add(const ServerDeleteConfirmed('lan'));
      await bloc.stream.firstWhere(
        (state) => state.servers.every((server) => server.id != 'lan'),
      );

      final state = bloc.state;
      expect(state.servers, hasLength(1));
      expect(state.statuses.containsKey('lan'), isFalse);
      expect(repository.deletedIds, ['lan']);
    });

    test('reloads the active profile when the active one is deleted',
        () async {
      repository.activeId = 'lan';
      await load();

      bloc.add(const ServerDeleteConfirmed('lan'));
      await bloc.stream.firstWhere(
        (state) => state.servers.every((server) => server.id != 'lan'),
      );

      expect(bloc.state.activeId, 'local');
    });

    test('records delete failures', () async {
      await load();
      repository.deleteError = StateError('corrupt store');

      bloc.add(const ServerDeleteConfirmed('lan'));
      await bloc.stream.firstWhere((state) => state.deletingId == null);

      expect(bloc.state.error, contains('corrupt store'));
      expect(bloc.state.servers, hasLength(2));
    });
  });

  group('ServerActivateRequested', () {
    test('activates the requested profile', () async {
      await load();

      bloc.add(const ServerActivateRequested('lan'));
      await bloc.stream.firstWhere((state) => state.activeId == 'lan');

      expect(repository.activatedIds, ['lan']);
      expect(repository.activeId, 'lan');
    });

    test('ignores activation of the already-active profile', () async {
      await load();
      repository.activatedIds.clear();

      bloc.add(const ServerActivateRequested('local'));
      await Future<void>.delayed(Duration.zero);

      expect(repository.activatedIds, isEmpty);
      expect(bloc.state.activeId, 'local');
    });

    test('ignores unknown ids', () async {
      await load();
      repository.activatedIds.clear();

      bloc.add(const ServerActivateRequested('nope'));
      await Future<void>.delayed(Duration.zero);

      expect(repository.activatedIds, isEmpty);
      expect(bloc.state.activeId, 'local');
    });

    test('records activation failures', () async {
      await load();
      repository.activateError = StateError('prefs down');

      bloc.add(const ServerActivateRequested('lan'));
      await bloc.stream.firstWhere((state) => state.error != null);

      expect(bloc.state.error, contains('prefs down'));
      expect(bloc.state.activeId, 'local');
    });
  });
}
