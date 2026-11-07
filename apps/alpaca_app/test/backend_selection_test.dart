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
      await _storeActiveProfile(BackendType.ollama, 'http://ollama:11434');
      final recorder = _Recorder();

      final deps = await AppDependencies.create(httpClient: recorder.client);
      await deps.chatRepository.listModels();
      await deps.modelRepository.listModels();

      expect(deps.modelRepository, isA<ModelRepositoryImpl>());
      expect(recorder.paths, ['/api/tags', '/api/tags']);
      expect(deps.modelRepository.capabilities.canPull, isTrue);
    });

    test('an LM Studio profile builds the LM Studio repositories', () async {
      await _storeActiveProfile(BackendType.lmStudio, 'http://studio:1234');
      final recorder = _Recorder();

      final deps = await AppDependencies.create(httpClient: recorder.client);
      await deps.chatRepository.listModels();
      await deps.modelRepository.listModels();

      expect(deps.modelRepository, isA<LmStudioModelRepository>());
      expect(recorder.paths, ['/api/v1/models', '/api/v1/models']);
      expect(deps.modelRepository.capabilities.canPull, isFalse);
      expect(deps.modelRepository.capabilities.canDelete, isFalse);
    });

    test(
      'the hint reaches LM Studio errors and the server repository',
      () async {
        await _storeActiveProfile(BackendType.lmStudio, 'http://studio:1234');
        const hint = 'Turn on the thing.';
        final failing = MockClient(
          (_) async => throw http.ClientException('refused'),
        );

        final deps = await AppDependencies.create(
          unreachableHint: hint,
          httpClient: failing,
        );

        await expectLater(
          deps.modelRepository.listModels(),
          throwsA(
            isA<Object>().having(
              (e) => e.toString(),
              'message',
              contains(hint),
            ),
          ),
        );
        expect(
          (deps.serverRepository as ServerRepositoryImpl).unreachableHint,
          hint,
        );
      },
    );

    test('there is no hint by default off web', () async {
      await _storeActiveProfile(BackendType.lmStudio, 'http://studio:1234');

      final deps = await AppDependencies.create();

      expect(
        (deps.serverRepository as ServerRepositoryImpl).unreachableHint,
        isNull,
      );
    });

    test('the web hint copy is the one the plan specifies', () {
      expect(
        lmStudioCorsHint,
        'Turn on Enable CORS in LM Studio, then check the address.',
      );
    });
  });
}
