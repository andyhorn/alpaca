import 'dart:convert';

import 'package:alpaca_app/src/app_dependencies.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:models_data/models_data.dart';
import 'package:servers_data/servers_data.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _storeActiveProfile(BackendType backendType, String url) async {
  final profile = ServerProfile(
    id: 'active',
    name: 'Active',
    url: url,
    addedAt: DateTime.utc(2026, 11, 6),
    backendType: backendType,
  );
  SharedPreferences.setMockInitialValues({
    serverListKey: jsonEncode([profile.toJson()]),
    activeServerIdKey: 'active',
  });
}

class _Recorder {
  final List<String> paths = [];

  MockClient get client => MockClient((request) async {
    paths.add(request.url.path);
    return http.Response('{"models":[]}', 200);
  });
}

void main() {
  group('AppDependencies.create', () {
    test('an Ollama profile builds the Ollama repositories', () async {
      await _storeActiveProfile(.ollama, 'http://ollama:11434');
      final recorder = _Recorder();

      final deps = await AppDependencies.create(httpClient: recorder.client);
      await deps.modelRepository.listModels();

      expect(deps.modelRepository, isA<ModelRepositoryImpl>());
      expect(recorder.paths, ['/api/tags']);
      expect(deps.modelRepository.capabilities.canPull, isTrue);
    });

    test('an LM Studio profile builds the LM Studio repositories', () async {
      await _storeActiveProfile(.lmStudio, 'http://studio:1234');
      final recorder = _Recorder();

      final deps = await AppDependencies.create(httpClient: recorder.client);
      await deps.modelRepository.listModels();

      expect(deps.modelRepository, isA<LmStudioModelRepository>());
      expect(recorder.paths, ['/api/v1/models']);
      // LM Studio 0.4 downloads models, but cannot cancel or delete them.
      expect(deps.modelRepository.capabilities.canPull, isTrue);
      expect(deps.modelRepository.capabilities.canCancelPull, isFalse);
      expect(deps.modelRepository.capabilities.canDelete, isFalse);
    });

    test('both backends get the Hugging Face catalog', () async {
      await _storeActiveProfile(.lmStudio, 'http://studio:1234');

      final deps = await AppDependencies.create(httpClient: _Recorder().client);

      expect(deps.catalogRepository, isA<HuggingFaceCatalogRepository>());
    });

    test('the catalog is shared across rebuilds', () async {
      await _storeActiveProfile(.ollama, 'http://ollama:11434');

      final first = await AppDependencies.create();
      final second = await AppDependencies.create();

      expect(
        identical(first.catalogRepository, second.catalogRepository),
        isTrue,
      );
    });
  });
}
