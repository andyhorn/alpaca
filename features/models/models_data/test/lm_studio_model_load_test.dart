import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_data/models_data.dart';
import 'package:models_domain/models_domain.dart';
import 'package:ollama_client/ollama_client.dart';

/// Resolve fixtures path relative to the workspace root.
/// This ensures paths work correctly whether running from test directory
/// or via `very_good test --recursive` (which creates temp directories).
String get _fixtures {
  final scriptDir = Directory.current;
  
  // Find the workspace root (alpaca/) by looking for pubspec.yaml
  // that contains 'alpaca_app' reference (unique to workspace root)
  String? workspaceRoot;
  var dir = scriptDir;
  
  for (int i = 0; i < 10; i++) {
    final pubspec = File('${dir.path}/pubspec.yaml');
    if (pubspec.existsSync()) {
      final content = pubspec.readAsStringSync();
      if (content.contains('alpaca_app')) {
        workspaceRoot = dir.path;
        break;
      }
    }
    
    final parent = dir.parent;
    if (parent.path == dir.path) break; // Reached filesystem root
    dir = parent;
  }
  
  if (workspaceRoot == null) {
    throw Exception('Could not find workspace root. Looked for pubspec.yaml with alpaca_app reference in parent directories.');
  }
  
  final fixturesPath = '$workspaceRoot/shared/lm_studio_client/test/fixtures';
  if (!File('$fixturesPath/load_response.json').existsSync()) {
    throw Exception('Could not find fixtures at $fixturesPath');
  }
  
  return fixturesPath;
}

Map<String, dynamic> _fixture(String name) {
  final text = File('$_fixtures/$name').readAsStringSync();
  return jsonDecode(text) as Map<String, dynamic>;
}

List<LmStudioModelDto> _models(Map<String, dynamic> listing) {
  final models = listing['models'] as List<dynamic>;
  return [
    for (final model in models)
      LmStudioModelDto.fromJson(model as Map<String, dynamic>),
  ];
}

class _FakeLmStudioClient extends LmStudioClient {
  _FakeLmStudioClient({required this.listing, this.loadError, this.unloadError})
    : super(Uri.parse('http://localhost:1234'));

  List<LmStudioModelDto> listing;
  final Object? loadError;
  final Object? unloadError;
  final List<String> calls = [];
  int? requestedContextLength;

  @override
  Future<List<LmStudioModelDto>> listModels() async {
    calls.add('list');
    return listing;
  }

  @override
  Future<LoadModelResponseDto> loadModel(
    String model, {
    int? contextLength,
  }) async {
    calls.add('load $model');
    requestedContextLength = contextLength;
    if (loadError case final error?) throw error;
    return LoadModelResponseDto.fromJson(_fixture('load_response.json'));
  }

  @override
  Future<UnloadModelResponseDto> unloadModel(String instanceId) async {
    calls.add('unload $instanceId');
    if (unloadError case final error?) throw error;
    return UnloadModelResponseDto.fromJson(_fixture('unload_response.json'));
  }
}

class _FakeOllamaClient extends OllamaClient {
  _FakeOllamaClient() : super(Uri.parse('http://localhost:11434'));
}

void main() {
  group('LmStudioModelRepository listing', () {
    test('maps loaded instances and the maximum context length', () async {
      final client = _FakeLmStudioClient(
        listing: _models(_fixture('native_models.json')),
      );

      final models = await LmStudioModelRepository(client).listModels();

      final loaded = models.firstWhere(
        (model) => model.name == 'qwen/qwen3.5-9b',
      );
      expect(loaded.instances, [
        const ModelInstance(id: 'qwen/qwen3.5-9b', contextLength: 8192),
      ]);
      expect(loaded.maxContextLength, 262144);
      final idle = models.firstWhere(
        (model) => model.name == 'prism-ml/bonsai-27b',
      );
      expect(idle.instances, isEmpty);
    });
  });

  group('LmStudioModelRepository load and unload mapping', () {
    test('loadModel sends the context length and maps the instance', () async {
      final client = _FakeLmStudioClient(
        listing: _models(_fixture('native_models.json')),
      );
      final repository = LmStudioModelRepository(client);

      final instance = await repository.loadModel('qwen/qwen3.5-9b', 8192);

      expect(client.requestedContextLength, 8192);
      expect(instance.id, 'qwen/qwen3.5-9b');
      expect(instance.contextLength, 8192);
    });

    test(
      'loadModel takes the context from the re-list, not the response',
      () async {
        final listing = _fixture('native_models.json');
        final qwen =
            (listing['models'] as List<dynamic>)[1] as Map<String, dynamic>;
        final instances = qwen['loaded_instances'] as List<dynamic>;
        final config =
            (instances.first as Map<String, dynamic>)['config']
                as Map<String, dynamic>;
        config['context_length'] = 32768;
        final client = _FakeLmStudioClient(listing: _models(listing));

        final instance = await LmStudioModelRepository(client)
            .loadModel('qwen/qwen3.5-9b', 32768);

        expect(client.calls, ['load qwen/qwen3.5-9b', 'list']);
        expect(instance.contextLength, 32768);
      },
    );

    test('loadModel leaves the context unknown when the re-list lacks the instance', () async {
      final client = _FakeLmStudioClient(listing: const []);

      final instance = await LmStudioModelRepository(client)
          .loadModel('qwen/qwen3.5-9b', 8192);

      expect(instance.id, 'qwen/qwen3.5-9b');
      expect(instance.contextLength, isNull);
    });

    test('loadModel propagates a server error and does not re-list', () async {
      final error = LmStudioApiException(
        _fixtureMessage('load_not_found.json'),
        statusCode: 404,
      );
      final client = _FakeLmStudioClient(listing: const [], loadError: error);

      await expectLater(
        LmStudioModelRepository(client).loadModel('nope/nope', 8192),
        throwsA(same(error)),
      );

      expect(client.calls, ['load nope/nope']);
    });

    test('unloadModel passes the instance id to the client', () async {
      final client = _FakeLmStudioClient(listing: const []);

      await LmStudioModelRepository(client).unloadModel('qwen/qwen3.5-9b:2');

      expect(client.calls, ['unload qwen/qwen3.5-9b:2']);
    });

    test('unloadModel propagates a failure', () async {
      final error = LmStudioApiException(
        _fixtureMessage('no_models_loaded.json'),
        statusCode: 400,
      );
      final client = _FakeLmStudioClient(listing: const [], unloadError: error);

      await expectLater(
        LmStudioModelRepository(client).unloadModel('gone'),
        throwsA(same(error)),
      );
    });
  });

  group('ModelRepositoryImpl load management', () {
    final repository = ModelRepositoryImpl(_FakeOllamaClient());

    test('loadModel throws UnsupportedError', () {
      expect(() => repository.loadModel('x', 1), throwsUnsupportedError);
    });

    test('unloadModel throws UnsupportedError', () {
      expect(() => repository.unloadModel('x'), throwsUnsupportedError);
    });
  });
}

String _fixtureMessage(String name) {
  final error = _fixture(name)['error'] as Map<String, dynamic>;
  return error['message'] as String;
}
