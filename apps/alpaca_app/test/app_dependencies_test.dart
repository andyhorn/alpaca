import 'dart:convert';

import 'package:alpaca_app/src/app_dependencies.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:models_data/models_data.dart';
import 'package:servers_data/servers_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object?> _profile(String id, String url) => {
  'id': id,
  'name': id,
  'url': url,
  'addedAt': DateTime.utc(2026, 11, 6).toIso8601String(),
};

void _store(List<Map<String, Object?>> profiles, String activeId) {
  SharedPreferences.setMockInitialValues({
    serverListKey: jsonEncode(profiles),
    activeServerIdKey: activeId,
  });
}

class _MemoryTokenStore implements TokenStore {
  final Map<String, String> tokens = {};

  @override
  Future<String?> read(String id) async => tokens[id];

  @override
  Future<void> write(String id, String token) async => tokens[id] = token;

  @override
  Future<void> delete(String id) async => tokens.remove(id);
}

class _Recorder {
  final List<Uri> urls = [];
  final List<String?> authorizations = [];

  MockClient get client => MockClient((request) async {
    urls.add(request.url);
    authorizations.add(request.headers['Authorization']);
    return http.Response('{"models":[]}', 200);
  });
}

void main() {
  group('AppDependencies.create', () {
    test('a stored profile builds the LM Studio repository', () async {
      _store([_profile('active', 'http://studio:1234')], 'active');
      final recorder = _Recorder();

      final deps = await AppDependencies.create(
        httpClient: recorder.client,
        tokenStore: _MemoryTokenStore(),
      );
      await deps.modelRepository!.listModels();

      expect(deps.modelRepository, isA<LmStudioModelRepository>());
      expect(recorder.urls.map((url) => url.path), ['/api/v1/models']);
    });

    test('the active profile token is sent as a bearer', () async {
      _store([
        _profile('active', 'http://studio:1234'),
        _profile('other', 'http://other:1234'),
      ], 'active');
      final tokens = _MemoryTokenStore()
        ..tokens['active'] = 'secret'
        ..tokens['other'] = 'unrelated';
      final recorder = _Recorder();

      final deps = await AppDependencies.create(
        httpClient: recorder.client,
        tokenStore: tokens,
      );
      await deps.modelRepository!.listModels();

      expect(recorder.authorizations, ['Bearer secret']);
    });

    test('a profile with no stored token sends no header', () async {
      _store([_profile('active', 'http://studio:1234')], 'active');
      final recorder = _Recorder();

      final deps = await AppDependencies.create(
        httpClient: recorder.client,
        tokenStore: _MemoryTokenStore(),
      );
      await deps.modelRepository!.listModels();

      expect(recorder.authorizations, [null]);
    });

    test('builds the Hugging Face catalog', () async {
      _store([_profile('active', 'http://studio:1234')], 'active');

      final deps = await AppDependencies.create(
        httpClient: _Recorder().client,
        tokenStore: _MemoryTokenStore(),
      );

      expect(deps.catalogRepository, isNotNull);
    });

    test('the catalog is shared across rebuilds', () async {
      _store([_profile('active', 'http://studio:1234')], 'active');

      final first = await AppDependencies.create(
        tokenStore: _MemoryTokenStore(),
      );
      final second = await AppDependencies.create(
        tokenStore: _MemoryTokenStore(),
      );

      expect(second.catalogRepository, same(first.catalogRepository));
    });

    test('a legacy Ollama active profile builds against LM Studio', () async {
      _store([
        {..._profile('old', 'http://old:11434'), 'backendType': 'ollama'},
        _profile('lm', 'http://studio:1234'),
      ], 'old');
      final recorder = _Recorder();

      final deps = await AppDependencies.create(
        httpClient: recorder.client,
        tokenStore: _MemoryTokenStore(),
      );
      await deps.modelRepository!.listModels();

      expect(recorder.urls.map((url) => url.host), ['studio']);
    });

    test('an empty store builds no model repository and no client', () async {
      SharedPreferences.setMockInitialValues({});
      final recorder = _Recorder();

      final deps = await AppDependencies.create(
        httpClient: recorder.client,
        tokenStore: _MemoryTokenStore(),
      );

      expect(deps.modelRepository, isNull);
      expect(deps.catalogRepository, isNotNull);
      expect(recorder.urls, isEmpty);
    });

    test('a store of only Ollama profiles builds no repository', () async {
      _store([
        {..._profile('old', 'http://old:11434'), 'backendType': 'ollama'},
      ], 'old');

      final deps = await AppDependencies.create(
        httpClient: _Recorder().client,
        tokenStore: _MemoryTokenStore(),
      );

      expect(deps.modelRepository, isNull);
    });
  });
}
