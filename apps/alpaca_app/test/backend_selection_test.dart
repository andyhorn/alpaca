import 'dart:convert';

import 'package:alpaca_app/src/app_dependencies.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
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
      await deps.chatRepository.listModels();
      await deps.modelRepository.listModels();

      expect(deps.modelRepository, isA<ModelRepositoryImpl>());
      expect(recorder.paths, ['/api/tags', '/api/tags']);
      expect(deps.modelRepository.capabilities.canPull, isTrue);
    });

    test('an LM Studio profile builds the LM Studio repositories', () async {
      await _storeActiveProfile(.lmStudio, 'http://studio:1234');
      final recorder = _Recorder();

      final deps = await AppDependencies.create(httpClient: recorder.client);
      await deps.chatRepository.listModels();
      await deps.modelRepository.listModels();

      expect(deps.modelRepository, isA<LmStudioModelRepository>());
      expect(recorder.paths, ['/api/v1/models', '/api/v1/models']);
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

    test(
      'the hint reaches LM Studio errors and the server repository',
      () async {
        await _storeActiveProfile(.lmStudio, 'http://studio:1234');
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
            isA<LmStudioNetworkException>().having(
              (e) => e.guidance,
              'guidance',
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
      await _storeActiveProfile(.lmStudio, 'http://studio:1234');

      final deps = await AppDependencies.create();

      expect(
        (deps.serverRepository as ServerRepositoryImpl).unreachableHint,
        isNull,
      );
    });
  });

  group('AppDependencies.create web_search', () {
    Future<List<String>> toolNames(Map<String, Object> prefs) async {
      SharedPreferences.setMockInitialValues(prefs);
      final deps = await AppDependencies.create(
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );
      return [for (final tool in deps.chatTools) tool.name];
    }

    test('is absent without a provider', () async {
      expect(
        await toolNames({webSearchExaKeyKey: 'k'}),
        isNot(contains('web_search')),
      );
    });

    test('is absent when the selected provider has no key', () async {
      expect(
        await toolNames({
          webSearchProviderKey: webSearchProviderExa,
          webSearchBraveKeyKey: 'k',
        }),
        isNot(contains('web_search')),
      );
      expect(
        await toolNames({
          webSearchProviderKey: webSearchProviderBrave,
          webSearchBraveKeyKey: '   ',
        }),
        isNot(contains('web_search')),
      );
    });

    test('is absent for an unknown provider', () async {
      expect(
        await toolNames({
          webSearchProviderKey: 'bing',
          webSearchExaKeyKey: 'k',
        }),
        isNot(contains('web_search')),
      );
    });

    test('is present with a provider and its key', () async {
      expect(
        await toolNames({
          webSearchProviderKey: webSearchProviderExa,
          webSearchExaKeyKey: 'k',
        }),
        contains('web_search'),
      );
      expect(
        await toolNames({
          webSearchProviderKey: webSearchProviderBrave,
          webSearchBraveKeyKey: 'k',
        }),
        contains('web_search'),
      );
    });

    test('uses the injected client with the selected provider', () async {
      SharedPreferences.setMockInitialValues({
        webSearchProviderKey: webSearchProviderBrave,
        webSearchBraveKeyKey: 'k',
      });
      final hosts = <String>[];
      final deps = await AppDependencies.create(
        httpClient: MockClient((request) async {
          hosts.add(request.url.host);
          return http.Response('{}', 200);
        }),
      );
      final tool = deps.chatTools.firstWhere((t) => t.name == 'web_search');

      final result = await tool.execute({'query': 'q'});

      expect(result.success, isTrue);
      expect(hosts, ['api.search.brave.com']);
    });
  });
}
