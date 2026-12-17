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
      readServerToken: ReadServerToken(repository),
      saveServerToken: SaveServerToken(repository),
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
      expect(state.statuses.values.map((status) => status.test?.reachable), [
        true,
        true,
      ]);
      expect(repository.testedUrls, hasLength(2));
    });

    test('surfaces connection failures as statuses, not errors', () async {
      repository.testResultsByURL['http://192.168.1.10:11434'] =
          ConnectionTest.failure(
            'Failed to reach LM Studio server at http://192.168.1.10:11434',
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

    test('a throwing testConnection lands in a failure status, not the '
        'bloc error', () async {
      repository.testError = StateError('boom');
      await load();

      final state = bloc.state;
      expect(state.error, isNull);
      expect(
        state.statuses.values.map((status) => status.test?.error),
        everyElement(contains('Bad state: boom')),
      );
    });
  });

  group('ServerTestRequested', () {
    test('retests a single profile', () async {
      await load();
      repository.testedUrls.clear();

      bloc.add(const ServerTestRequested('lan'));
      await bloc.stream.firstWhere(
        (state) => !state.statuses['lan']!.isChecking,
      );

      expect(repository.testedUrls, ['http://192.168.1.10:11434']);
      expect(bloc.state.statuses['lan']?.test?.reachable, isTrue);
    });

    test('ignores unknown ids', () async {
      await load();
      repository.testedUrls.clear();

      bloc.add(const ServerTestRequested('nope'));
      await Future<void>.delayed(Duration.zero);

      expect(repository.testedUrls, isEmpty);
    });
  });

  group('ServerAddSubmitted and ServerEditSubmitted', () {
    test('the first server added to an empty list becomes active', () async {
      repository.servers.clear();
      repository.activeId = null;
      bloc.add(const ServersLoadRequested());
      await bloc.stream.firstWhere((state) => !state.isLoading);
      expect(bloc.state.activeId, isNull);

      bloc.add(
        const ServerAddSubmitted(name: 'First', url: 'http://first:1234'),
      );
      final firstWithServer = await bloc.stream.firstWhere(
        (state) => state.servers.isNotEmpty,
      );

      expect(firstWithServer.activeId, 'new-1');
      await bloc.stream.firstWhere(
        (state) => !state.isSaving && state.statuses['new-1'] != null,
      );
      expect(bloc.state.activeId, 'new-1');
    });

    test('adding to a non-empty list keeps the active profile', () async {
      await load();

      bloc.add(
        const ServerAddSubmitted(name: 'Extra', url: 'http://extra:1234'),
      );
      await bloc.stream.firstWhere(
        (state) =>
            !state.isSaving &&
            state.servers.any((server) => server.id == 'new-3'),
      );

      expect(bloc.state.activeId, 'local');
    });

    test('adds a new profile and tests its connection', () async {
      await load();
      repository.testedUrls.clear();

      bloc.add(
        const ServerAddSubmitted(name: 'New box', url: 'http://newbox:11434'),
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

    test('stores the typed token for the new profile id', () async {
      await load();

      bloc.add(
        const ServerAddSubmitted(
          name: 'New box',
          url: 'http://newbox:11434',
          token: 'secret',
        ),
      );
      await bloc.stream.firstWhere(
        (state) =>
            !state.isSaving &&
            state.servers.any((server) => server.id == 'new-3'),
      );

      expect(repository.tokens['new-3'], 'secret');
      expect(repository.testedTokens.last, 'secret');
    });

    test('an empty token on add stores nothing', () async {
      await load();

      bloc.add(const ServerAddSubmitted(name: 'N', url: 'http://n:11434'));
      await bloc.stream.firstWhere(
        (state) =>
            !state.isSaving &&
            state.servers.any((server) => server.id == 'new-3'),
      );

      expect(repository.tokens, isEmpty);
    });

    test('a failed token save on edit still shows the edit', () async {
      await load();
      repository.saveTokenError = const TokenStorageException();
      repository.testedUrls.clear();

      bloc.add(
        const ServerEditSubmitted(
          id: 'lan',
          name: 'Renamed',
          url: 'http://10.0.0.5:11434',
          token: 'new',
        ),
      );
      await bloc.stream.firstWhere(
        (state) => !state.isSaving && state.tokenError != null,
      );

      final lan = bloc.state.servers.firstWhere((server) => server.id == 'lan');
      expect(lan.name, 'Renamed');
      expect(lan.url, 'http://10.0.0.5:11434');
      expect(bloc.state.statuses['lan']?.isChecking, isFalse);
      expect(repository.testedUrls, ['http://10.0.0.5:11434']);
      expect(
        bloc.state.tokenError,
        'Could not update the token in the Keychain.',
      );
    });

    test('a failed token save on add still lists the server', () async {
      await load();
      repository.saveTokenError = const TokenStorageException();

      bloc.add(
        const ServerAddSubmitted(
          name: 'Extra',
          url: 'http://extra:1234',
          token: 'secret',
        ),
      );
      await bloc.stream.firstWhere(
        (state) => !state.isSaving && state.tokenError != null,
      );

      expect(bloc.state.servers.any((server) => server.id == 'new-3'), isTrue);
      expect(bloc.state.statuses['new-3']?.isChecking, isFalse);
      expect(
        bloc.state.tokenError,
        'Could not update the token in the Keychain.',
      );
      expect(repository.tokens, isEmpty);
    });

    test('a null token on edit keeps the saved token', () async {
      repository.tokens['lan'] = 'keep';
      await load();

      bloc.add(
        const ServerEditSubmitted(
          id: 'lan',
          name: 'Renamed',
          url: 'http://10.0.0.5:11434',
        ),
      );
      await bloc.stream.firstWhere(
        (state) => !state.isSaving && state.servers.length == 2,
      );

      expect(repository.tokens['lan'], 'keep');
    });

    test('an empty token on edit removes the saved token', () async {
      repository.tokens['lan'] = 'old-token';
      await load();

      bloc.add(
        const ServerEditSubmitted(
          id: 'lan',
          name: 'LAN box',
          url: 'http://192.168.1.10:11434',
          token: '',
        ),
      );
      await bloc.stream.firstWhere(
        (state) => !state.isSaving && state.servers.length == 2,
      );

      expect(repository.tokens.containsKey('lan'), isFalse);
    });

    test('a new token on edit replaces the saved one', () async {
      repository.tokens['lan'] = 'old';
      await load();

      bloc.add(
        const ServerEditSubmitted(
          id: 'lan',
          name: 'LAN box',
          url: 'http://192.168.1.10:11434',
          token: 'new',
        ),
      );
      await bloc.stream.firstWhere(
        (state) => !state.isSaving && state.servers.length == 2,
      );

      expect(repository.tokens['lan'], 'new');
    });

    test('status checks send the stored token of each profile', () async {
      repository.tokens['lan'] = 'lan-token';

      await load();

      expect(repository.testedTokens, unorderedEquals([null, 'lan-token']));
    });

    test('updates name and url in place, re-testing the new url', () async {
      await load();
      repository.testedUrls.clear();

      bloc.add(
        const ServerEditSubmitted(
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

    test('an edit for a vanished profile is a silent no-op', () async {
      await load();

      bloc.add(
        const ServerEditSubmitted(
          id: 'vanished',
          name: 'Ghost',
          url: 'http://ghost:11434',
        ),
      );
      await bloc.stream.firstWhere((state) => !state.isSaving);

      expect(bloc.state.servers, hasLength(2));
      expect(bloc.state.error, isNull);
    });

    test('records submission failures and stays reusable', () async {
      await load();
      repository.addError = StateError('disk full');

      bloc.add(const ServerAddSubmitted(name: 'X', url: 'http://x:11434'));
      await bloc.stream.firstWhere((state) => !state.isSaving);

      expect(bloc.state.error, contains('disk full'));
      expect(bloc.state.servers, hasLength(2));

      // A later, valid submission still works.
      repository.addError = null;
      bloc.add(
        const ServerAddSubmitted(name: 'Retry', url: 'http://retry:11434'),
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

    test('reloads the active profile when the active one is deleted', () async {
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

    test('deleting the last profile leaves an empty list', () async {
      // Start from a single-profile store so the delete hits the last.
      repository.servers.removeWhere((server) => server.id == 'lan');
      await load();

      bloc.add(const ServerDeleteConfirmed('local'));
      await bloc.stream.firstWhere(
        (state) => state.deletingId == null && state.servers.isEmpty,
      );

      expect(bloc.state.servers, isEmpty);
      expect(bloc.state.statuses, isEmpty);
      expect(bloc.state.activeId, isNull);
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
