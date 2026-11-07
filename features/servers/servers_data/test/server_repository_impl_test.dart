import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ollama_client/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servers_data/servers_data.dart';
import 'package:servers_domain/servers_domain.dart';

/// The default test server answers `GET /api/version` successfully.
MockClient _versionClient([
  Map<String, dynamic> body = const {'version': '0.40.11'},
]) {
  return MockClient((_) async => http.Response(jsonEncode(body), 200));
}

Future<ServerRepositoryImpl> _createRepository({
  Map<String, Object> values = const {},
  http.Client? httpClient,
  Duration? testTimeout,
}) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  var counter = 0;
  return ServerRepositoryImpl(
    prefs,
    clientFactory: (uri) => OllamaClient(
      uri,
      client: httpClient,
      requestTimeout: testTimeout ?? ServerRepositoryImpl.connectionTestTimeout,
    ),
    idGenerator: () => 'id-${++counter}',
  );
}

ServerProfile _profile({
  String id = 'id-1',
  String name = 'Local',
  String url = 'http://localhost:11434',
}) {
  return ServerProfile(
    id: id,
    name: name,
    url: url,
    addedAt: DateTime.utc(2026, 11, 5),
  );
}

void main() {
  group('seeding (legacy migration)', () {
    test('seeds one profile from a valid legacy URL', () async {
      const legacy = 'http://192.168.1.10:11434';
      final repository = await _createRepository(
        values: {legacyServerUrlKey: legacy},
      );

      final profiles = await repository.listServers();

      expect(profiles, hasLength(1));
      expect(profiles.single.name, '192.168.1.10');
      expect(profiles.single.url, legacy);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(activeServerIdKey), profiles.single.id);
    });

    test('seeds the default when the legacy pref is absent', () async {
      final repository = await _createRepository();

      final profiles = await repository.listServers();

      expect(profiles, hasLength(1));
      expect(profiles.single.url, defaultServerUrl);
      expect(profiles.single.name, 'localhost');
    });

    test('seeds the default when the legacy URL is invalid', () async {
      for (final invalid in const ['not a url', 'ftp://example.com', '']) {
        final repository = await _createRepository(
          values: {legacyServerUrlKey: invalid},
        );

        final profiles = await repository.listServers();

        expect(
          profiles.single.url,
          defaultServerUrl,
          reason: 'legacy value "$invalid"',
        );
      }
    });

    test('treats a corrupt stored list as empty and re-seeds', () async {
      final repository = await _createRepository(
        values: {serverListKey: 'garbage'},
      );

      final profiles = await repository.listServers();

      expect(profiles, hasLength(1));
      expect(profiles.single.url, defaultServerUrl);
    });

    test(
      'treats well-formed wrong-shape values as empty and re-seeds',
      () async {
        // JSON that parses but is not a list of profiles must heal, not
        // crash the app's startup path (getActiveServer → create).
        for (final bad in const ['null', '{}', '[1, "x"]', '{"id": 1}']) {
          final repository = await _createRepository(
            values: {serverListKey: bad},
          );

          final active = await repository.getActiveServer();

          expect(active.url, defaultServerUrl, reason: 'stored value "$bad"');
        }
      },
    );

    test('never writes the legacy pref', () async {
      const legacy = 'http://10.0.0.9:11434';
      final repository = await _createRepository(
        values: {legacyServerUrlKey: legacy},
        httpClient: _versionClient(),
      );
      await repository.getActiveServer();
      await repository.addServer(name: 'Other', url: 'http://other:11434');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(legacyServerUrlKey), legacy);
    });
  });

  group('system prompts', () {
    test('survive rebuilding the repository from the same storage', () async {
      final repository = await _createRepository();
      final seed = (await repository.listServers()).single;
      const prompts = SystemPromptConfiguration(
        globalPrompt: 'Be brief.',
        modelPrompts: {'llama3': 'Be formal.'},
      );
      await repository.updateServer(seed.copyWith(prompts: prompts));

      final prefs = await SharedPreferences.getInstance();
      SharedPreferences.setMockInitialValues({
        for (final key in prefs.getKeys()) key: prefs.get(key)!,
      });
      final restarted = ServerRepositoryImpl(
        await SharedPreferences.getInstance(),
      );

      final profiles = await restarted.listServers();
      expect(profiles.single.prompts, equals(prompts));
    });

    test('default to empty for profiles stored without prompts', () async {
      final legacy = jsonEncode([
        {
          'id': 'old',
          'name': 'Old',
          'url': 'http://localhost:11434',
          'addedAt': '2026-11-01T00:00:00.000Z',
        },
      ]);
      final repository = await _createRepository(
        values: {serverListKey: legacy, activeServerIdKey: 'old'},
      );

      final profiles = await repository.listServers();

      expect(
        profiles.single.prompts,
        equals(const SystemPromptConfiguration()),
      );
    });
  });

  group('CRUD', () {
    test('addServer persists the profile and keeps ordering', () async {
      final repository = await _createRepository();
      final seed = (await repository.listServers()).single;

      final added = await repository.addServer(
        name: 'LAN box',
        url: 'http://10.0.0.5:11434',
      );

      final profiles = await repository.listServers();
      expect(profiles.map((profile) => profile.id), [seed.id, added.id]);
      expect(added.id, isNot(seed.id));
      expect(added.name, 'LAN box');
      expect(added.url, 'http://10.0.0.5:11434');
    });

    test(
      'updateServer replaces name and url, preserving id and addedAt',
      () async {
        final repository = await _createRepository();
        final seed = (await repository.listServers()).single;

        await repository.updateServer(
          seed.copyWith(name: 'Renamed', url: 'http://192.168.0.2:11434'),
        );

        final profiles = await repository.listServers();
        expect(profiles.single.name, 'Renamed');
        expect(profiles.single.url, 'http://192.168.0.2:11434');
        expect(profiles.single.id, seed.id);
        expect(profiles.single.addedAt, seed.addedAt);
      },
    );

    test('updateServer with an unknown id leaves the list unchanged', () async {
      final repository = await _createRepository();
      final before = await repository.listServers();

      await repository.updateServer(_profile(id: 'nope'));

      final after = await repository.listServers();
      expect(
        after.map((profile) => profile.id),
        before.map((profile) => profile.id),
      );
      expect(
        after.map((profile) => profile.url),
        before.map((profile) => profile.url),
      );
    });

    test('deleteServer removes the profile', () async {
      final repository = await _createRepository();
      final seed = (await repository.listServers()).single;
      final other = await repository.addServer(
        name: 'Other',
        url: 'http://other:11434',
      );

      await repository.deleteServer(other.id);

      final profiles = await repository.listServers();
      expect(profiles.map((profile) => profile.id), [seed.id]);
    });

    test('deleting a non-active profile keeps the active one', () async {
      final repository = await _createRepository();
      final seed = (await repository.listServers()).single;
      final other = await repository.addServer(
        name: 'Other',
        url: 'http://other:11434',
      );

      await repository.deleteServer(other.id);

      expect((await repository.getActiveServer()).id, seed.id);
    });
  });

  group('active server', () {
    test('getActiveServer returns the seeded profile', () async {
      final repository = await _createRepository();
      final seed = (await repository.listServers()).single;

      expect((await repository.getActiveServer()).id, seed.id);
    });

    test('setActiveServer switches the active profile', () async {
      final repository = await _createRepository();
      final other = await repository.addServer(
        name: 'Other',
        url: 'http://other:11434',
      );

      await repository.setActiveServer(other.id);

      expect((await repository.getActiveServer()).id, other.id);
    });

    test('setActiveServer ignores ids that do not exist', () async {
      final repository = await _createRepository();
      final seed = (await repository.listServers()).single;

      await repository.setActiveServer('nope');

      expect((await repository.getActiveServer()).id, seed.id);
    });

    test('getActiveServer falls back to the first profile when the active '
        'id points nowhere, and repairs the stored id', () async {
      final repository = await _createRepository();
      await repository.addServer(name: 'Other', url: 'http://other:11434');
      final prefs = await SharedPreferences.getInstance();
      prefs.setString(activeServerIdKey, 'vanished');

      final active = await repository.getActiveServer();

      expect(active.id, (await repository.listServers()).first.id);
      // Second read: the stored id now matches, so the fallback path is not
      // taken again.
      expect((await repository.getActiveServer()).id, active.id);
      expect(prefs.getString(activeServerIdKey), active.id);
    });

    test(
      'deleting the active profile activates the first remaining one',
      () async {
        final repository = await _createRepository();
        final seed = (await repository.listServers()).single;
        await repository.addServer(name: 'Second', url: 'http://second:11434');
        await repository.addServer(name: 'Third', url: 'http://third:11434');

        await repository.deleteServer(seed.id);

        expect((await repository.getActiveServer()).name, 'Second');
      },
    );

    test('deleting the last profile re-seeds the localhost default', () async {
      final repository = await _createRepository();
      final seed = (await repository.listServers()).single;
      await repository.deleteServer(seed.id);

      final profiles = await repository.listServers();
      expect(profiles, hasLength(1));
      expect(profiles.single.url, defaultServerUrl);
      expect(profiles.single.name, 'localhost');
      expect((await repository.getActiveServer()).id, profiles.single.id);
    });

    test('delete-last re-seeds the default, not the legacy URL', () async {
      final repository = await _createRepository(
        values: {legacyServerUrlKey: 'http://192.168.1.10:11434'},
      );
      final seed = (await repository.listServers()).single;
      expect(seed.url, 'http://192.168.1.10:11434'); // first-run migration

      await repository.deleteServer(seed.id);

      final profiles = await repository.listServers();
      expect(profiles.single.url, defaultServerUrl);
      expect(profiles.single.name, 'localhost');
    });
  });

  group('listModelNames', () {
    test('returns the names the server reports for the profile', () async {
      final repository = await _createRepository(
        httpClient: MockClient((request) async {
          expect(request.url.path, '/api/tags');
          return http.Response(
            jsonEncode({
              'models': [
                for (final name in ['llama3:8b', 'qwen3:4b'])
                  {
                    'name': name,
                    'model': name,
                    'modified_at': '2026-11-05T10:00:00Z',
                    'size': 1,
                    'digest': 'abc',
                  },
              ],
            }),
            200,
          );
        }),
      );
      final seed = (await repository.listServers()).single;

      final names = await repository.listModelNames(seed.id);

      expect(names, equals(['llama3:8b', 'qwen3:4b']));
    });

    test('throws when the server cannot be reached', () async {
      final repository = await _createRepository(
        httpClient: MockClient(
          (_) async => throw http.ClientException('Connection refused'),
        ),
      );
      final seed = (await repository.listServers()).single;

      expect(
        repository.listModelNames(seed.id),
        throwsA(isA<OllamaException>()),
      );
    });

    test('throws for an unknown server id', () async {
      final repository = await _createRepository(httpClient: _versionClient());

      expect(repository.listModelNames('missing'), throwsStateError);
    });
  });

  group('testConnection', () {
    test('reports the version and latency on success', () async {
      final repository = await _createRepository(httpClient: _versionClient());

      final result = await repository.testConnection(
        url: 'http://localhost:11434',
        backendType: .ollama,
      );

      expect(result.reachable, isTrue);
      expect(result.version, '0.40.11');
      expect(result.latency, isNotNull);
      expect(result.latency!.isNegative, isFalse);
      expect(result.error, isNull);
    });

    test('reports transport failures as unreachable', () async {
      final repository = await _createRepository(
        httpClient: MockClient(
          (_) async => throw http.ClientException('Connection refused'),
        ),
      );

      final result = await repository.testConnection(
        url: 'http://localhost:11434',
        backendType: .ollama,
      );

      expect(result.reachable, isFalse);
      expect(result.error, contains('Failed to reach Ollama server'));
      expect(result.version, isNull);
      expect(result.latency, isNull);
    });

    test('reports a 200 without a version as a readable failure', () async {
      final repository = await _createRepository(
        httpClient: MockClient(
          (_) async => http.Response('{"error":"Unexpected endpoint"}', 200),
        ),
      );

      final result = await repository.testConnection(
        url: 'http://localhost:1234',
        backendType: .ollama,
      );

      expect(result.reachable, isFalse);
      expect(result.error, contains('did not answer like Ollama'));
    });

    test('reports API errors with the server message', () async {
      final repository = await _createRepository(
        httpClient: MockClient(
          (_) async =>
              http.Response(jsonEncode({'error': 'service unavailable'}), 503),
        ),
      );

      final result = await repository.testConnection(
        url: 'http://localhost:11434',
        backendType: .ollama,
      );

      expect(result.reachable, isFalse);
      expect(result.error, 'service unavailable');
    });

    test('reports timeouts as unreachable', () async {
      final repository = await _createRepository(
        httpClient: MockClient((_) => Completer<http.Response>().future),
        testTimeout: const Duration(milliseconds: 50),
      );

      final result = await repository.testConnection(
        url: 'http://localhost:11434',
        backendType: .ollama,
      );

      expect(result.reachable, isFalse);
      expect(result.error, contains('did not respond within'));
    });
  });
}
