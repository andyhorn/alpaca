import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:servers_data/servers_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/memory_token_store.dart';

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
}

Future<ServerRepositoryImpl> _create({
  required http.Client lmStudioHttp,
  Map<String, Object> values = const {},
}) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  var counter = 0;
  return ServerRepositoryImpl(
    prefs,
    MemoryTokenStore(),
    lmStudioClientFactory: (uri, {tokenProvider}) => LmStudioClient(
      uri,
      tokenProvider: tokenProvider,
      client: lmStudioHttp,
      requestTimeout: const Duration(milliseconds: 100),
    ),
    idGenerator: () => 'id-${++counter}',
  );
}

MockClient _ok(_Calls calls) => MockClient((request) async {
  calls.requests.add(request);
  return http.Response(jsonEncode(_modelsBody), 200);
});

void main() {
  group('testConnection', () {
    test('calls GET /api/v1/models and reports latency', () async {
      final calls = _Calls();
      final repository = await _create(lmStudioHttp: _ok(calls));

      final result = await repository.testConnection(url: 'http://studio:1234');

      expect(result.reachable, isTrue);
      expect(result.latency, isNotNull);
      expect(result.error, isNull);
      expect(calls.requests, hasLength(1));
      expect(calls.requests.single.method, 'GET');
      expect(calls.requests.single.url.path, '/api/v1/models');
    });

    test(
      'sends no credentials, so a pass proves nothing about a token',
      () async {
        final calls = _Calls();
        final repository = await _create(lmStudioHttp: _ok(calls));

        await repository.testConnection(url: 'http://studio:1234');

        expect(calls.requests.single.headers['Authorization'], isNull);
      },
    );

    test('reports a transport failure', () async {
      final repository = await _create(
        lmStudioHttp: MockClient(
          (_) async => throw http.ClientException('refused'),
        ),
      );

      final result = await repository.testConnection(url: 'http://studio:1234');

      expect(result.reachable, isFalse);
      expect(result.error, contains('Failed to reach LM Studio'));
      expect(result.latency, isNull);
    });

    test('reports an API error with the server message', () async {
      final repository = await _create(
        lmStudioHttp: MockClient(
          (_) async => http.Response('{"error":"nope"}', 500),
        ),
      );

      final result = await repository.testConnection(url: 'http://studio:1234');

      expect(result.reachable, isFalse);
      expect(result.error, contains('nope'));
    });

    test('reports a 200 with an error body as a failure', () async {
      final repository = await _create(
        lmStudioHttp: MockClient(
          (_) async => http.Response('{"error":"Unexpected endpoint"}', 200),
        ),
      );

      final result = await repository.testConnection(url: 'http://studio:1234');

      expect(result.reachable, isFalse);
      expect(result.error, isNotEmpty);
    });

    test('reports a timeout as unreachable', () async {
      final repository = await _create(
        lmStudioHttp: MockClient((_) => Completer<http.Response>().future),
      );

      final result = await repository.testConnection(url: 'http://studio:1234');

      expect(result.reachable, isFalse);
    });
  });

  group('transient LM Studio clients', () {
    test('testConnection closes the client after success', () async {
      final spy = _CloseSpyClient(_ok(_Calls()));
      final repository = await _create(lmStudioHttp: spy);

      await repository.testConnection(url: 'http://studio:1234');

      expect(spy.closeCount, 1);
    });

    test('testConnection closes the client after a failure', () async {
      final spy = _CloseSpyClient(
        MockClient((_) async => http.Response('{"error":"nope"}', 500)),
      );
      final repository = await _create(lmStudioHttp: spy);

      final result = await repository.testConnection(url: 'http://studio:1234');

      expect(result.reachable, isFalse);
      expect(spy.closeCount, 1);
    });
  });
}
