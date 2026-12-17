import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servers_data/servers_data.dart';
import 'package:servers_domain/servers_domain.dart';

import 'support/memory_token_store.dart';

/// The default test server answers `GET /api/v1/models` successfully.
MockClient _modelsClient() {
  return MockClient(
    (_) async => http.Response(jsonEncode({'models': <Object>[]}), 200),
  );
}

Future<ServerRepositoryImpl> _createRepository({
  Map<String, Object> values = const {},
  http.Client? httpClient,
  Duration? testTimeout,
  TokenStore? tokens,
}) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  var counter = 0;
  return ServerRepositoryImpl(
    prefs,
    tokens ?? MemoryTokenStore(),
    lmStudioClientFactory: (uri, {tokenProvider}) => LmStudioClient(
      uri,
      tokenProvider: tokenProvider,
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
  group('empty store', () {
    test('lists no servers and has no active server', () async {
      final repository = await _createRepository();

      expect(await repository.listServers(), isEmpty);
      expect(await repository.getActiveServer(), isNull);
    });

    test('reading an empty store creates no keys', () async {
      final repository = await _createRepository();
      await repository.listServers();
      await repository.getActiveServer();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(serverListKey), isFalse);
      expect(prefs.containsKey(activeServerIdKey), isFalse);
    });

    test('a corrupt stored list reads as empty', () async {
      final repository = await _createRepository(
        values: {serverListKey: 'garbage'},
      );

      expect(await repository.listServers(), isEmpty);
      expect(await repository.getActiveServer(), isNull);
    });

    test('well-formed wrong-shape values read as empty', () async {
      for (final bad in const ['null', '{}', '[1, "x"]', '{"id": 1}']) {
        final repository = await _createRepository(
          values: {serverListKey: bad},
        );

        expect(
          await repository.getActiveServer(),
          isNull,
          reason: 'stored value "$bad"',
        );
        expect(await repository.listServers(), isEmpty);
      }
    });

    test('the next write replaces a corrupt stored list', () async {
      final repository = await _createRepository(
        values: {serverListKey: 'garbage'},
      );

      final added = await repository.addServer(
        name: 'Fresh',
        url: 'http://fresh:1234',
      );

      final profiles = await repository.listServers();
      expect(profiles.map((profile) => profile.id), [added.id]);
      expect((await repository.getActiveServer())?.id, added.id);
    });
  });

  group('stored Ollama profiles', () {
    Map<String, Object?> stored(String id, {String? backendType}) => {
      'id': id,
      'name': id,
      'url': 'http://$id:1234',
      'addedAt': '2026-11-01T00:00:00.000Z',
      'backendType': ?backendType,
    };

    Future<ServerRepositoryImpl> repositoryWith(
      List<Map<String, Object?>> items,
    ) {
      return _createRepository(
        values: {serverListKey: jsonEncode(items)},
        httpClient: _modelsClient(),
      );
    }

    test('an explicit ollama profile is dropped', () async {
      final repository = await repositoryWith([
        stored('studio', backendType: 'lmStudio'),
        stored('ollama-box', backendType: 'ollama'),
      ]);

      final profiles = await repository.listServers();

      expect(profiles.map((profile) => profile.id), ['studio']);
    });

    test('an lmStudio profile is kept', () async {
      final repository = await repositoryWith([
        stored('studio', backendType: 'lmStudio'),
      ]);

      final profiles = await repository.listServers();

      expect(profiles.map((profile) => profile.id), ['studio']);
    });

    test('a profile with no backendType is kept', () async {
      final repository = await repositoryWith([stored('keyless')]);

      final profiles = await repository.listServers();

      expect(profiles.map((profile) => profile.id), ['keyless']);
    });

    test('profiles written without the key survive every later load', () async {
      final repository = await repositoryWith([stored('keyless')]);
      await repository.addServer(name: 'Second', url: 'http://second:1234');

      final profiles = await repository.listServers();

      expect(profiles.map((profile) => profile.id), ['keyless', 'id-1']);
    });

    test('round trip keeps exactly the lmStudio profiles', () async {
      final repository = await repositoryWith([
        stored('studio', backendType: 'lmStudio'),
        stored('ollama-box', backendType: 'ollama'),
      ]);

      await repository.addServer(name: 'Second', url: 'http://second:1234');

      final profiles = await repository.listServers();
      expect(profiles.map((profile) => profile.id), ['studio', 'id-1']);
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonDecode(prefs.getString(serverListKey)!) as List<dynamic>;
      expect(raw, hasLength(2));
      expect(
        raw.every(
          (item) => !(item as Map<String, dynamic>).containsKey('backendType'),
        ),
        isTrue,
      );
    });

    test('a store of only ollama profiles reads as empty', () async {
      final repository = await repositoryWith([
        stored('ollama-box', backendType: 'ollama'),
      ]);

      expect(await repository.listServers(), isEmpty);
      expect(await repository.getActiveServer(), isNull);
    });

    test('a stale active id is cleared when the list reads as empty', () async {
      SharedPreferences.setMockInitialValues({
        serverListKey: jsonEncode([stored('old', backendType: 'ollama')]),
        activeServerIdKey: 'old',
      });
      final prefs = await SharedPreferences.getInstance();
      final repository = ServerRepositoryImpl(
        prefs,
        MemoryTokenStore(),
        idGenerator: () => 'fresh',
      );

      expect(await repository.getActiveServer(), isNull);
      expect(prefs.containsKey(activeServerIdKey), isFalse);

      await repository.addServer(name: 'New', url: 'http://new:1234');

      expect((await repository.getActiveServer())?.id, 'fresh');
    });
  });

  group('stored profiles with a prompts key', () {
    test('still load, ignoring the removed field', () async {
      final stored = jsonEncode([
        {
          'id': 'old',
          'name': 'Old',
          'url': 'http://localhost:11434',
          'addedAt': '2026-11-01T00:00:00.000Z',
          'prompts': {
            'globalPrompt': 'Be brief.',
            'modelPrompts': {'llama3': 'Be formal.'},
          },
        },
      ]);
      final repository = await _createRepository(
        values: {serverListKey: stored, activeServerIdKey: 'old'},
      );

      final profiles = await repository.listServers();

      expect(profiles.single.id, equals('old'));
      expect(profiles.single.name, equals('Old'));
    });
  });

  group('CRUD', () {
    test('addServer persists the profile and keeps ordering', () async {
      final repository = await _createRepository();
      final first = await repository.addServer(
        name: 'First',
        url: 'http://first:1234',
      );

      final added = await repository.addServer(
        name: 'LAN box',
        url: 'http://10.0.0.5:1234',
      );

      final profiles = await repository.listServers();
      expect(profiles.map((profile) => profile.id), [first.id, added.id]);
      expect(added.id, isNot(first.id));
      expect(added.name, 'LAN box');
      expect(added.url, 'http://10.0.0.5:1234');
    });

    test(
      'updateServer replaces name and url, preserving id and addedAt',
      () async {
        final repository = await _createRepository();
        final first = await repository.addServer(
          name: 'First',
          url: 'http://first:1234',
        );

        await repository.updateServer(
          first.copyWith(name: 'Renamed', url: 'http://192.168.0.2:1234'),
        );

        final profiles = await repository.listServers();
        expect(profiles.single.name, 'Renamed');
        expect(profiles.single.url, 'http://192.168.0.2:1234');
        expect(profiles.single.id, first.id);
        expect(profiles.single.addedAt, first.addedAt);
      },
    );

    test('updateServer with an unknown id leaves the list unchanged', () async {
      final repository = await _createRepository();
      await repository.addServer(name: 'First', url: 'http://first:1234');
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
      final first = await repository.addServer(
        name: 'First',
        url: 'http://first:1234',
      );
      final other = await repository.addServer(
        name: 'Other',
        url: 'http://other:1234',
      );

      await repository.deleteServer(other.id);

      final profiles = await repository.listServers();
      expect(profiles.map((profile) => profile.id), [first.id]);
    });

    test('deleting a non-active profile keeps the active one', () async {
      final repository = await _createRepository();
      final first = await repository.addServer(
        name: 'First',
        url: 'http://first:1234',
      );
      final other = await repository.addServer(
        name: 'Other',
        url: 'http://other:1234',
      );

      await repository.deleteServer(other.id);

      expect((await repository.getActiveServer())?.id, first.id);
    });
  });

  group('active server', () {
    test('addServer activates the first profile', () async {
      final repository = await _createRepository();

      final first = await repository.addServer(
        name: 'First',
        url: 'http://first:1234',
      );

      expect((await repository.getActiveServer())?.id, first.id);
    });

    test('addServer keeps the active profile when one exists', () async {
      final repository = await _createRepository();
      final first = await repository.addServer(
        name: 'First',
        url: 'http://first:1234',
      );

      await repository.addServer(name: 'Second', url: 'http://second:1234');

      expect((await repository.getActiveServer())?.id, first.id);
    });

    test('addServer activates the new profile when the stored active id '
        'points nowhere', () async {
      final repository = await _createRepository();
      await repository.addServer(name: 'First', url: 'http://first:1234');
      final prefs = await SharedPreferences.getInstance();
      prefs.setString(activeServerIdKey, 'vanished');

      final added = await repository.addServer(
        name: 'Second',
        url: 'http://second:1234',
      );

      expect(prefs.getString(activeServerIdKey), added.id);
    });

    test('setActiveServer switches the active profile', () async {
      final repository = await _createRepository();
      await repository.addServer(name: 'First', url: 'http://first:1234');
      final other = await repository.addServer(
        name: 'Other',
        url: 'http://other:1234',
      );

      await repository.setActiveServer(other.id);

      expect((await repository.getActiveServer())?.id, other.id);
    });

    test('setActiveServer ignores ids that do not exist', () async {
      final repository = await _createRepository();
      final first = await repository.addServer(
        name: 'First',
        url: 'http://first:1234',
      );

      await repository.setActiveServer('nope');

      expect((await repository.getActiveServer())?.id, first.id);
    });

    test('getActiveServer falls back to the first profile when the active '
        'id points nowhere, and repairs the stored id', () async {
      final repository = await _createRepository();
      await repository.addServer(name: 'First', url: 'http://first:1234');
      await repository.addServer(name: 'Other', url: 'http://other:1234');
      final prefs = await SharedPreferences.getInstance();
      prefs.setString(activeServerIdKey, 'vanished');

      final active = await repository.getActiveServer();

      expect(active?.id, (await repository.listServers()).first.id);
      // Second read: the stored id now matches, so the fallback path is not
      // taken again.
      expect((await repository.getActiveServer())?.id, active?.id);
      expect(prefs.getString(activeServerIdKey), active?.id);
    });

    test(
      'deleting the active profile activates the first remaining one',
      () async {
        final repository = await _createRepository();
        final first = await repository.addServer(
          name: 'First',
          url: 'http://first:1234',
        );
        await repository.addServer(name: 'Second', url: 'http://second:1234');
        await repository.addServer(name: 'Third', url: 'http://third:1234');

        await repository.deleteServer(first.id);

        expect((await repository.getActiveServer())?.name, 'Second');
      },
    );

    test('deleting the last profile leaves an empty list and no active '
        'id', () async {
      final repository = await _createRepository();
      final first = await repository.addServer(
        name: 'First',
        url: 'http://first:1234',
      );

      await repository.deleteServer(first.id);

      expect(await repository.listServers(), isEmpty);
      expect(await repository.getActiveServer(), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(activeServerIdKey), isFalse);
    });

    test('adding after deleting the last one activates the new one', () async {
      final repository = await _createRepository();
      final first = await repository.addServer(
        name: 'First',
        url: 'http://first:1234',
      );
      await repository.deleteServer(first.id);

      final added = await repository.addServer(
        name: 'Again',
        url: 'http://again:1234',
      );

      expect((await repository.getActiveServer())?.id, added.id);
    });
  });

  group('tokens', () {
    test(
      'saveToken stores it under the profile id, not in the profile',
      () async {
        final tokens = MemoryTokenStore();
        final repository = await _createRepository(tokens: tokens);
        final added = await repository.addServer(
          name: 'First',
          url: 'http://first:1234',
        );

        await repository.saveToken(added.id, 'secret');

        expect(tokens.tokens, {added.id: 'secret'});
        expect(await repository.readToken(added.id), 'secret');
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(serverListKey), isNot(contains('secret')));
        expect(
          prefs.getKeys().map(prefs.get).join(),
          isNot(contains('secret')),
        );
      },
    );

    test('an empty token removes the stored one', () async {
      final tokens = MemoryTokenStore()..tokens['a'] = 'secret';
      final repository = await _createRepository(tokens: tokens);

      await repository.saveToken('a', '');

      expect(tokens.tokens, isEmpty);
      expect(await repository.readToken('a'), isNull);
    });

    test('a failed read means no token', () async {
      final tokens = MemoryTokenStore()
        ..tokens['a'] = 'secret'
        ..readError = StateError('keychain locked');
      final repository = await _createRepository(tokens: tokens);

      expect(await repository.readToken('a'), isNull);
    });

    test('a failed write is reported to the caller', () async {
      final tokens = MemoryTokenStore()
        ..writeError = StateError('no entitlement');
      final repository = await _createRepository(tokens: tokens);

      await expectLater(
        repository.saveToken('a', 'secret'),
        throwsA(isA<TokenStorageException>()),
      );
    });

    test('a failed write or delete is reported without the token', () async {
      final tokens = MemoryTokenStore()
        ..writeError = StateError('no entitlement secret')
        ..deleteError = StateError('no entitlement');
      final repository = await _createRepository(tokens: tokens);

      for (final token in ['secret', '']) {
        try {
          await repository.saveToken('a', token);
          fail('expected a TokenStorageException');
        } on TokenStorageException catch (error) {
          expect(
            error.toString(),
            'Could not update the token in the Keychain.',
          );
          expect(error.toString(), isNot(contains('secret')));
        }
      }
    });

    test('deleteServer removes the token', () async {
      final tokens = MemoryTokenStore();
      final repository = await _createRepository(tokens: tokens);
      final first = await repository.addServer(
        name: 'First',
        url: 'http://first:1234',
      );
      await repository.saveToken(first.id, 'secret');

      await repository.deleteServer(first.id);

      expect(tokens.tokens, isEmpty);
    });

    test('deleteServer continues when the token delete throws', () async {
      final tokens = MemoryTokenStore();
      final repository = await _createRepository(tokens: tokens);
      final first = await repository.addServer(
        name: 'First',
        url: 'http://first:1234',
      );
      final second = await repository.addServer(
        name: 'Second',
        url: 'http://second:1234',
      );
      tokens.deleteError = StateError('keychain locked');

      await repository.deleteServer(first.id);

      final remaining = await repository.listServers();
      expect(remaining.map((profile) => profile.id), [second.id]);
      expect((await repository.getActiveServer())?.id, second.id);
    });

    test('testConnection sends the given token as a bearer', () async {
      String? seen;
      final repository = await _createRepository(
        httpClient: MockClient((request) async {
          seen = request.headers['Authorization'];
          return http.Response(jsonEncode({'models': <Object>[]}), 200);
        }),
      );

      await repository.testConnection(
        url: 'http://localhost:1234',
        token: 'secret',
      );

      expect(seen, 'Bearer secret');
    });

    test('testConnection reports a rejected token', () async {
      final repository = await _createRepository(
        httpClient: MockClient((_) async => http.Response('', 401)),
      );

      final result = await repository.testConnection(
        url: 'http://localhost:1234',
        token: 'wrong',
      );

      expect(result.reachable, isFalse);
      expect(result.error, contains('rejected the token'));
    });
  });

  group('testConnection', () {
    test('reports latency on success', () async {
      final repository = await _createRepository(httpClient: _modelsClient());

      final result = await repository.testConnection(
        url: 'http://localhost:1234',
      );

      expect(result.reachable, isTrue);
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
        url: 'http://localhost:1234',
      );

      expect(result.reachable, isFalse);
      expect(result.error, contains('Failed to reach LM Studio server'));
      expect(result.latency, isNull);
    });

    test('reports a 200 error body as a readable failure', () async {
      final repository = await _createRepository(
        httpClient: MockClient(
          (_) async => http.Response('{"error":"Unexpected endpoint"}', 200),
        ),
      );

      final result = await repository.testConnection(
        url: 'http://localhost:1234',
      );

      expect(result.reachable, isFalse);
      expect(result.error, 'Unexpected endpoint');
    });

    test('reports API errors with the server message', () async {
      final repository = await _createRepository(
        httpClient: MockClient(
          (_) async =>
              http.Response(jsonEncode({'error': 'service unavailable'}), 503),
        ),
      );

      final result = await repository.testConnection(
        url: 'http://localhost:1234',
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
        url: 'http://localhost:1234',
      );

      expect(result.reachable, isFalse);
      expect(result.error, contains('did not respond within'));
    });
  });
}
