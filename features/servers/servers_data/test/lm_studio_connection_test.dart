import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:ollama_client/ollama_client.dart';
import 'package:servers_data/servers_data.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _modelsBody = {
  'models': [
    {
      'key': 'qwen/qwen3.5-9b',
      'type': 'llm',
      'loaded_instances': [
        {'id': 'qwen/qwen3.5-9b'},
      ],
    },
    {'key': 'embed', 'type': 'embedding'},
    {'key': 'llama-3', 'type': 'llm'},
  ],
};

class _CloseSpyClient extends http.BaseClient {
  _CloseSpyClient(this._inner);

  final http.Client _inner;
  int closeCount = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _inner.send(request);
  }

  @override
  void close() => closeCount++;
}

class _Calls {
  final List<http.BaseRequest> requests = [];
  final List<String?> hints = [];
}

Future<ServerRepositoryImpl> _create({
  required http.Client lmStudioHttp,
  http.Client? ollamaHttp,
  String? unreachableHint,
  _Calls? calls,
  Map<String, Object> values = const {},
}) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  var counter = 0;
  return ServerRepositoryImpl(
    prefs,
    unreachableHint: unreachableHint,
    clientFactory: (uri) => OllamaClient(uri, client: ollamaHttp),
    lmStudioClientFactory: (uri, {unreachableHint}) {
      calls?.hints.add(unreachableHint);
      return LmStudioClient(
        uri,
        client: lmStudioHttp,
        unreachableHint: unreachableHint,
        requestTimeout: const Duration(milliseconds: 100),
      );
    },
    idGenerator: () => 'id-${++counter}',
  );
}

MockClient _ok(_Calls calls) => MockClient((request) async {
  calls.requests.add(request);
  return http.Response(jsonEncode(_modelsBody), 200);
});

void main() {
  group('testConnection for LM Studio', () {
    test(
      'calls GET /api/v1/models and reports latency without a version',
      () async {
        final calls = _Calls();
        final repository = await _create(lmStudioHttp: _ok(calls));

        final result = await repository.testConnection(
          url: 'http://studio:1234',
          backendType: .lmStudio,
        );

        expect(result.reachable, isTrue);
        expect(result.version, isNull);
        expect(result.latency, isNotNull);
        expect(result.error, isNull);
        expect(calls.requests, hasLength(1));
        expect(calls.requests.single.method, 'GET');
        expect(calls.requests.single.url.path, '/api/v1/models');
      },
    );

    test(
      'sends no credentials, so a pass proves nothing about a token',
      () async {
        final calls = _Calls();
        final repository = await _create(lmStudioHttp: _ok(calls));

        await repository.testConnection(
          url: 'http://studio:1234',
          backendType: .lmStudio,
        );

        expect(calls.requests.single.headers['Authorization'], isNull);
      },
    );

    test('reports a transport failure with the unreachable hint', () async {
      final repository = await _create(
        lmStudioHttp: MockClient(
          (_) async => throw http.ClientException('refused'),
        ),
        unreachableHint: 'Turn on Enable CORS.',
      );

      final result = await repository.testConnection(
        url: 'http://studio:1234',
        backendType: .lmStudio,
      );

      expect(result.reachable, isFalse);
      expect(result.error, contains('Turn on Enable CORS.'));
      expect(result.latency, isNull);
    });

    test('passes the repository hint to the client factory', () async {
      final calls = _Calls();
      final repository = await _create(
        lmStudioHttp: _ok(calls),
        unreachableHint: 'hint',
        calls: calls,
      );

      await repository.testConnection(
        url: 'http://studio:1234',
        backendType: .lmStudio,
      );

      expect(repository.unreachableHint, 'hint');
      expect(calls.hints, ['hint']);
    });

    test('reports an API error with the server message', () async {
      final repository = await _create(
        lmStudioHttp: MockClient(
          (_) async => http.Response('{"error":"nope"}', 500),
        ),
      );

      final result = await repository.testConnection(
        url: 'http://studio:1234',
        backendType: .lmStudio,
      );

      expect(result.reachable, isFalse);
      expect(result.error, contains('nope'));
    });

    test('reports a 200 with an error body as a failure', () async {
      final repository = await _create(
        lmStudioHttp: MockClient(
          (_) async => http.Response('{"error":"Unexpected endpoint"}', 200),
        ),
      );

      final result = await repository.testConnection(
        url: 'http://studio:1234',
        backendType: .lmStudio,
      );

      expect(result.reachable, isFalse);
      expect(result.error, isNotEmpty);
    });

    test('reports a timeout as unreachable', () async {
      final repository = await _create(
        lmStudioHttp: MockClient((_) => Completer<http.Response>().future),
      );

      final result = await repository.testConnection(
        url: 'http://studio:1234',
        backendType: .lmStudio,
      );

      expect(result.reachable, isFalse);
    });
  });

  group('testConnection for Ollama', () {
    test('still asks the Ollama client for its version', () async {
      final calls = _Calls();
      final repository = await _create(
        lmStudioHttp: _ok(calls),
        ollamaHttp: MockClient((request) async {
          expect(request.url.path, '/api/version');
          return http.Response('{"version":"0.40.11"}', 200);
        }),
      );

      final result = await repository.testConnection(
        url: 'http://ollama:11434',
        backendType: .ollama,
      );

      expect(result.version, '0.40.11');
      expect(calls.requests, isEmpty);
    });
  });

  group('transient LM Studio clients', () {
    test('testConnection closes the client after success', () async {
      final spy = _CloseSpyClient(_ok(_Calls()));
      final repository = await _create(lmStudioHttp: spy);

      await repository.testConnection(
        url: 'http://studio:1234',
        backendType: .lmStudio,
      );

      expect(spy.closeCount, 1);
    });

    test('testConnection closes the client after a failure', () async {
      final spy = _CloseSpyClient(
        MockClient((_) async => http.Response('{"error":"nope"}', 500)),
      );
      final repository = await _create(lmStudioHttp: spy);

      final result = await repository.testConnection(
        url: 'http://studio:1234',
        backendType: .lmStudio,
      );

      expect(result.reachable, isFalse);
      expect(spy.closeCount, 1);
    });

    test('listModelNames closes the client', () async {
      final spy = _CloseSpyClient(_ok(_Calls()));
      final repository = await _create(lmStudioHttp: spy);
      final profile = await repository.addServer(
        name: 'Studio',
        url: 'http://studio:1234',
        backendType: .lmStudio,
      );

      await repository.listModelNames(profile.id);

      expect(spy.closeCount, 1);
    });
  });

  group('listModelNames', () {
    test('uses the LM Studio client for an LM Studio profile', () async {
      final calls = _Calls();
      final repository = await _create(lmStudioHttp: _ok(calls));
      final profile = await repository.addServer(
        name: 'Studio',
        url: 'http://studio:1234',
        backendType: .lmStudio,
      );

      final names = await repository.listModelNames(profile.id);

      expect(names, ['qwen/qwen3.5-9b', 'llama-3']);
      expect(calls.requests.single.url.path, '/api/v1/models');
    });

    test('uses the Ollama client for an Ollama profile', () async {
      final calls = _Calls();
      final repository = await _create(
        lmStudioHttp: _ok(calls),
        ollamaHttp: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'models': [
                {
                  'name': 'llama3',
                  'model': 'llama3',
                  'modified_at': '2026-01-01T00:00:00Z',
                  'size': 1,
                  'digest': 'abc',
                },
              ],
            }),
            200,
          ),
        ),
      );
      final profile = await repository.addServer(
        name: 'Ollama',
        url: 'http://ollama:11434',
      );

      final names = await repository.listModelNames(profile.id);

      expect(names, ['llama3']);
      expect(calls.requests, isEmpty);
    });
  });

  group('addServer', () {
    test('stores the backend type and defaults to Ollama', () async {
      final repository = await _create(lmStudioHttp: _ok(_Calls()));

      final studio = await repository.addServer(
        name: 'Studio',
        url: 'http://studio:1234',
        backendType: .lmStudio,
      );
      final ollama = await repository.addServer(
        name: 'Ollama',
        url: 'http://ollama:11434',
      );

      expect(studio.backendType, BackendType.lmStudio);
      expect(ollama.backendType, BackendType.ollama);
      final stored = await repository.listServers();
      expect(stored.last.backendType, BackendType.ollama);
    });
  });
}
