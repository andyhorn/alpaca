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

class _Recorder {
  final List<Uri> urls = [];

  MockClient get client => MockClient((request) async {
    urls.add(request.url);
    return http.Response('{"models":[]}', 200);
  });
}

void main() {
  group('AppDependencies.create', () {
    test('a stored profile builds the LM Studio repository', () async {
      _store([_profile('active', 'http://studio:1234')], 'active');
      final recorder = _Recorder();

      final deps = await AppDependencies.create(httpClient: recorder.client);
      await deps.modelRepository!.listModels();

      expect(deps.modelRepository, isA<LmStudioModelRepository>());
      expect(recorder.urls.map((url) => url.path), ['/api/v1/models']);
    });

    test('builds the Hugging Face catalog', () async {
      _store([_profile('active', 'http://studio:1234')], 'active');

      final deps = await AppDependencies.create(httpClient: _Recorder().client);

      expect(deps.catalogRepository, isNotNull);
    });

    test('the catalog is shared across rebuilds', () async {
      _store([_profile('active', 'http://studio:1234')], 'active');

      final first = await AppDependencies.create();
      final second = await AppDependencies.create();

      expect(second.catalogRepository, same(first.catalogRepository));
    });

    test('a legacy Ollama active profile builds against LM Studio', () async {
      _store([
        {..._profile('old', 'http://old:11434'), 'backendType': 'ollama'},
        _profile('lm', 'http://studio:1234'),
      ], 'old');
      final recorder = _Recorder();

      final deps = await AppDependencies.create(httpClient: recorder.client);
      await deps.modelRepository!.listModels();

      expect(recorder.urls.map((url) => url.host), ['studio']);
    });

    test('an empty store builds no model repository and no client', () async {
      SharedPreferences.setMockInitialValues({});
      final recorder = _Recorder();

      final deps = await AppDependencies.create(httpClient: recorder.client);

      expect(deps.modelRepository, isNull);
      expect(deps.catalogRepository, isNotNull);
      expect(recorder.urls, isEmpty);
    });

    test('a store of only Ollama profiles builds no repository', () async {
      _store([
        {..._profile('old', 'http://old:11434'), 'backendType': 'ollama'},
      ], 'old');

      final deps = await AppDependencies.create(httpClient: _Recorder().client);

      expect(deps.modelRepository, isNull);
    });
  });
}
