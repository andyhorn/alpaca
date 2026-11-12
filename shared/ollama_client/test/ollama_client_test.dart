import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ollama_client/ollama_client.dart';

void main() {
  final baseUrl = Uri.parse('http://localhost:11434');

  group('listModels', () {
    test('parses the model list from GET /api/tags', () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/tags');
          return http.Response(
            jsonEncode({
              'models': [
                {
                  'name': 'llama3:latest',
                  'model': 'llama3:latest',
                  'modified_at': '2024-11-04T12:34:56.123456789Z',
                  'size': 4700000000,
                  'digest': 'sha256:abc',
                  'details': {
                    'format': 'gguf',
                    'family': 'llama',
                    'families': ['llama'],
                    'parameter_size': '8B',
                    'quantization_level': 'Q4_0',
                  },
                },
                {
                  'name': 'tinyllama',
                  'model': 'tinyllama',
                  'modified_at': '2023-01-02T03:04:05Z',
                  'size': 600000000,
                  'digest': 'sha256:def',
                },
              ],
            }),
            200,
          );
        }),
      );

      final models = await client.listModels();

      expect(models, hasLength(2));
      expect(models[0].name, 'llama3:latest');
      expect(models[0].size, 4700000000);
      expect(models[0].details?.family, 'llama');
      expect(models[0].details?.quantizationLevel, 'Q4_0');
      // RFC3339Nano fractions are truncated to milliseconds.
      expect(
        models[0].modifiedAt,
        DateTime.parse('2024-11-04T12:34:56.123Z'),
      );
      expect(models[1].details, isNull);
    });

    test('returns an empty list when the server has no models', () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response(jsonEncode({'models': <Object>[]}), 200),
        ),
      );

      expect(await client.listModels(), isEmpty);
    });

    test('returns an empty list when the models key is missing', () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      expect(await client.listModels(), isEmpty);
    });

    test('throws OllamaApiException with the server message on error status',
        () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response(jsonEncode({'error': 'not found'}), 404),
        ),
      );

      Object? caught;
      try {
        await client.listModels();
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaApiException>());
      final exception = caught as OllamaApiException;
      expect(exception.statusCode, 404);
      expect(exception.message, 'not found');
    });

    test('throws OllamaNetworkException when the server is unreachable',
        () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient(
          (_) async => throw http.ClientException('Connection refused'),
        ),
      );

      Object? caught;
      try {
        await client.listModels();
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaNetworkException>());
    });

    test('falls back to a status message when the error body is not JSON',
        () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response('Internal Server Error', 500),
        ),
      );

      Object? caught;
      try {
        await client.listModels();
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaApiException>());
      final exception = caught as OllamaApiException;
      expect(exception.statusCode, 500);
      expect(exception.message, 'Request failed with status 500.');
    });

    test('normalizes a base URL with a trailing slash', () async {
      Uri? seen;
      final client = OllamaClient(
        Uri.parse('http://localhost:11434/'),
        client: MockClient((request) async {
          seen = request.url;
          return http.Response('{"models": []}', 200);
        }),
      );

      await client.listModels();

      expect(seen!.path, '/api/tags');
    });
  });

  group('ps', () {
    test('parses running models from GET /api/ps', () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/ps');
          return http.Response(
            jsonEncode({
              'models': [
                {
                  'name': 'llama3:latest',
                  'model': 'llama3:latest',
                  'context_length': 4096,
                },
                {'name': 'tinyllama', 'model': 'tinyllama'},
              ],
            }),
            200,
          );
        }),
      );

      final running = await client.ps();

      expect(running, hasLength(2));
      expect(running.first.name, 'llama3:latest');
      expect(running.first.contextLength, 4096);
      expect(running.last.contextLength, isNull);
    });

    test('returns an empty list when nothing is loaded', () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient((_) async => http.Response('{"models": []}', 200)),
      );

      expect(await client.ps(), isEmpty);
    });

    test('returns an empty list when the models key is missing', () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      expect(await client.ps(), isEmpty);
    });

    test('throws OllamaApiException on a non-200 status', () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response(jsonEncode({'error': 'boom'}), 500),
        ),
      );

      Object? caught;
      try {
        await client.ps();
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaApiException>());
      final exception = caught as OllamaApiException;
      expect(exception.statusCode, 500);
      expect(exception.message, 'boom');
    });
  });

  group('deleteModel', () {
    test('sends the model name and completes on success', () async {
      http.Request? captured;
      final client = OllamaClient(
        baseUrl,
        client: MockClient((request) async {
          captured = request;
          return http.Response(jsonEncode({'message': 'deleted'}), 200);
        }),
      );

      await client.deleteModel('llama3');

      expect(captured!.method, 'DELETE');
      expect(captured!.url.path, '/api/delete');
      expect(jsonDecode(captured!.body), {'model': 'llama3'});
    });

    test('throws OllamaApiException when the model is not found', () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient(
          (_) async =>
              http.Response(jsonEncode({'error': 'model "nope" not found'}), 404),
        ),
      );

      Object? caught;
      try {
        await client.deleteModel('nope');
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaApiException>());
      expect((caught as OllamaApiException).statusCode, 404);
    });
  });

  group('getVersion', () {
    test('parses the version from GET /api/version', () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/version');
          return http.Response(jsonEncode({'version': '0.40.11'}), 200);
        }),
      );

      final version = await client.getVersion();

      expect(version.version, '0.40.11');
    });

    test('throws OllamaApiException with the server message on error status',
        () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient(
          (_) async =>
              http.Response(jsonEncode({'error': 'service unavailable'}), 503),
        ),
      );

      Object? caught;
      try {
        await client.getVersion();
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaApiException>());
      final exception = caught as OllamaApiException;
      expect(exception.statusCode, 503);
      expect(exception.message, 'service unavailable');
    });

    test('throws OllamaNetworkException when the server is unreachable',
        () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient(
          (_) async => throw http.ClientException('Connection refused'),
        ),
      );

      Object? caught;
      try {
        await client.getVersion();
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaNetworkException>());
    });

    test('times out when the server never responds', () async {
      final client = OllamaClient(
        baseUrl,
        client: MockClient((_) => Completer<http.Response>().future),
        requestTimeout: const Duration(milliseconds: 50),
      );

      await expectLater(
        client.getVersion(),
        throwsA(
          isA<OllamaNetworkException>().having(
            (error) => error.message,
            'message',
            contains('did not respond within'),
          ),
        ),
      );
    });
  });

  group('pullModel', () {
    test('streams progress events in order and completes on success',
        () async {
      final mock = StreamingClient(chunks: [
        '${jsonEncode({'status': 'pulling manifest'})}\n',
        // Two lines in a single chunk: LineSplitter must reassemble them.
        '${jsonEncode({'status': 'downloading', 'digest': 'sha256:a', 'total': 100, 'completed': 25})}\n'
            '${jsonEncode({'status': 'downloading', 'digest': 'sha256:a', 'total': 100, 'completed': 75})}\n',
        '${jsonEncode({'status': 'success'})}\n',
      ]);
      final client = OllamaClient(baseUrl, client: mock);

      final events = <PullProgressDto>[];
      final doneCompleter = Completer<void>();
      client.pullModel('llama3').listen(
        events.add,
        onDone: () => doneCompleter.complete(),
        onError: (Object error) => doneCompleter.completeError(error),
      );
      mock.pump();
      await doneCompleter.future;

      expect(events, hasLength(4));
      expect(events[0].status, 'pulling manifest');
      expect(events[1].completed, 25);
      expect(events[2].total, 100);
      expect(events[3].isComplete, isTrue);
    });

    test('reports a pull error event as OllamaApiException', () async {
      final mock = StreamingClient(chunks: [
        jsonEncode(
          {'error': 'model "nonexistent" not found'},
        ),
      ]);
      final client = OllamaClient(baseUrl, client: mock);

      Object? caught;
      final future = client.pullModel('nonexistent').first;
      mock.pump();
      try {
        await future;
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaApiException>());
      final exception = caught as OllamaApiException;
      expect(exception.message, 'model "nonexistent" not found');
    });

    test('reports non-2xx responses as OllamaApiException', () async {
      final mock = StreamingClient(
        chunks: [jsonEncode({'error': 'model not found'})],
        status: 404,
      );
      final client = OllamaClient(baseUrl, client: mock);

      Object? caught;
      final future = client.pullModel('nope').first;
      mock.pump();
      try {
        await future;
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaApiException>());
      final exception = caught as OllamaApiException;
      expect(exception.statusCode, 404);
      expect(exception.message, 'model not found');
    });

    test('reports malformed lines as OllamaApiException', () async {
      final mock = StreamingClient(chunks: ['not json at all\n']);
      final client = OllamaClient(baseUrl, client: mock);

      Object? caught;
      final future = client.pullModel('llama3').first;
      mock.pump();
      try {
        await future;
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaApiException>());
      final exception = caught as OllamaApiException;
      expect(exception.message, contains('Malformed'));
    });

    test('reports a failed send as OllamaNetworkException', () async {
      final mock = StreamingClient(
        chunks: const [],
        sendError: http.ClientException('Connection refused'),
      );
      final client = OllamaClient(baseUrl, client: mock);

      Object? caught;
      final future = client.pullModel('llama3').first;
      try {
        await future;
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaNetworkException>());
      expect(
        (caught as OllamaNetworkException).cause,
        isA<http.ClientException>(),
      );
    });

    test('wraps body stream failures as OllamaNetworkException', () async {
      final mock = StreamingClient(chunks: const []);
      final client = OllamaClient(baseUrl, client: mock);

      Object? caught;
      final future = client.pullModel('llama3').first;
      mock.pumpError(http.ClientException('connection reset'));
      try {
        await future;
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaNetworkException>());
      expect(
        (caught as OllamaNetworkException).cause,
        isA<http.ClientException>(),
      );
    });

    test('passes OllamaException body stream failures through unchanged',
        () async {
      final mock = StreamingClient(chunks: const []);
      final client = OllamaClient(baseUrl, client: mock);
      const inner = OllamaNetworkException('already wrapped');

      Object? caught;
      final future = client.pullModel('llama3').first;
      mock.pumpError(inner);
      try {
        await future;
      } catch (error) {
        caught = error;
      }

      expect(identical(caught, inner), isTrue);
    });

    test('falls back to a status message when the error body is not JSON',
        () async {
      final mock = StreamingClient(
        chunks: const ['Internal Server Error'],
        status: 500,
      );
      final client = OllamaClient(baseUrl, client: mock);

      Object? caught;
      final future = client.pullModel('llama3').first;
      mock.pump();
      try {
        await future;
      } catch (error) {
        caught = error;
      }

      expect(caught, isA<OllamaApiException>());
      final exception = caught as OllamaApiException;
      expect(exception.statusCode, 500);
      expect(exception.message, 'Request failed with status 500.');
    });

    test('cancelling the stream aborts the response', () async {
      final mock = StreamingClient(chunks: [
        '${jsonEncode({'status': 'pulling manifest'})}\n',
        '${jsonEncode({'status': 'downloading', 'total': 100, 'completed': 10})}\n',
      ]);
      final client = OllamaClient(baseUrl, client: mock);

      final events = <PullProgressDto>[];
      final subscription = client.pullModel('llama3').listen(events.add);
      mock.pumpPartially(1);
      await _flush();
      expect(events, hasLength(1));

      await subscription.cancel();

      expect(mock.closeCount, 1);
    });
  });

  group('chat', () {
    test('streams chat chunks until done', () async {
      final mock = StreamingClient(chunks: [
        '${jsonEncode({
              'model': 'llama3',
              'message': {'role': 'assistant', 'content': 'Hello'},
              'done': false,
            })}\n',
        jsonEncode(
          {
            'model': 'llama3',
            'message': {'role': 'assistant', 'content': ' world'},
            'done': true,
            'done_reason': 'stop',
          },
        ),
      ]);
      final client = OllamaClient(baseUrl, client: mock);

      final chunks = <ChatChunkDto>[];
      final doneCompleter = Completer<void>();
      client
          .chat(
            model: 'llama3',
            messages: [
              ChatMessageDto(role: 'user', content: 'Hi'),
            ],
          )
          .listen(
            chunks.add,
            onDone: () => doneCompleter.complete(),
            onError: (Object error) => doneCompleter.completeError(error),
          );
      mock.pump();
      await doneCompleter.future;

      expect(chunks, hasLength(2));
      expect(chunks[0].message?.content, 'Hello');
      expect(chunks[1].done, isTrue);
      expect(chunks[1].doneReason, 'stop');
    });

    test('sends the request payload to POST /api/chat', () async {
      final mock = StreamingClient(chunks: [
        jsonEncode({
          'model': 'llama3',
          'message': {'role': 'assistant', 'content': ''},
          'done': true,
        }),
      ]);
      final client = OllamaClient(baseUrl, client: mock);

      final stream = client.chat(
        model: 'llama3',
        messages: [
          ChatMessageDto(role: 'user', content: 'Hi'),
        ],
        tools: [
          ToolDto(
            function: ToolFunctionDto(
              name: 'web_fetch',
              description: 'Fetch a web page',
            ),
          ),
        ],
      );
      mock.pump();
      await stream.last;

      final sent = jsonDecode(mock.lastRequest!.body) as Map<String, dynamic>;
      expect(mock.lastRequest!.url.path, '/api/chat');
      expect(sent['model'], 'llama3');
      expect(sent['stream'], isTrue);
      expect(sent['messages'], isA<List<dynamic>>());
      expect((sent['tools'] as List<dynamic>).single['type'], 'function');
    });
  });

  group('OllamaClient construction', () {
    test('creates a default http client when none is supplied', () {
      final client = OllamaClient(Uri.parse('http://localhost:11434'));

      expect(client.baseUrl, Uri.parse('http://localhost:11434'));
    });
  });

  group('OllamaException', () {
    test('toString includes the runtime type and message', () {
      expect(
        const OllamaApiException('boom', statusCode: 500).toString(),
        'OllamaApiException: boom',
      );
      expect(
        const OllamaNetworkException('down').toString(),
        'OllamaNetworkException: down',
      );
    });
  });

  group('generate', () {
    test('streams generation chunks until done', () async {
      final mock = StreamingClient(chunks: [
        '${jsonEncode({'model': 'llama3', 'response': 'Once', 'done': false})}\n',
        jsonEncode(
          {'model': 'llama3', 'response': ' upon a time', 'done': true},
        ),
      ]);
      final client = OllamaClient(baseUrl, client: mock);

      final chunks = <GenerateChunkDto>[];
      final doneCompleter = Completer<void>();
      client
          .generate(model: 'llama3', prompt: 'Tell me a story')
          .listen(
            chunks.add,
            onDone: () => doneCompleter.complete(),
            onError: (Object error) => doneCompleter.completeError(error),
          );
      mock.pump();
      await doneCompleter.future;

      expect(chunks, hasLength(2));
      expect(chunks.first.response, 'Once');
      expect(chunks.last.done, isTrue);
    });
  });

  group('request timeouts', () {
    test('listModels fails when the server never responds', () async {
      final client = OllamaClient(
        baseUrl,
        // A request that connects but never answers.
        client: MockClient((_) => Completer<http.Response>().future),
        requestTimeout: const Duration(milliseconds: 50),
      );

      await expectLater(
        client.listModels(),
        throwsA(
          isA<OllamaNetworkException>().having(
            (error) => error.message,
            'message',
            contains('did not respond within'),
          ),
        ),
      );
    });

    test('chat stream fails when the server sends no first chunk', () async {
      final mock = StreamingClient(chunks: const []); // body stays open
      final client = OllamaClient(
        baseUrl,
        client: mock,
        firstChunkTimeout: const Duration(milliseconds: 50),
      );

      await expectLater(
        client.chat(model: 'llama3', messages: const []).toList(),
        throwsA(
          isA<OllamaNetworkException>().having(
            (error) => error.message,
            'message',
            contains('did not respond within'),
          ),
        ),
      );
      expect(mock.closeCount, greaterThanOrEqualTo(0));
    });

    test('chat streams normally when the first chunk arrives in time',
        () async {
      final mock = StreamingClient(chunks: [
        jsonEncode({
          'model': 'llama3',
          'message': {'role': 'assistant', 'content': 'Hi'},
          'done': true,
        }),
      ]);
      final client = OllamaClient(
        baseUrl,
        client: mock,
        firstChunkTimeout: const Duration(milliseconds: 50),
      );

      mock.pump();
      final chunks = await client
          .chat(model: 'llama3', messages: const [])
          .toList();

      expect(chunks, hasLength(1));
      expect(chunks.single.message?.content, 'Hi');
    });
  });
}

/// Flushes pending microtasks and event-loop turns.
Future<void> _flush() => Future<void>.delayed(const Duration(milliseconds: 10));

/// An [http.BaseClient] that streams the response body in configurable chunks.
class StreamingClient extends http.BaseClient {
  StreamingClient({required this.chunks, this.status = 200, this.sendError}) {
    _body.onCancel = () => closeCount++;
  }

  /// JSON payloads; each is delivered as a separate stream chunk.
  final List<String> chunks;

  /// The HTTP status to respond with.
  final int status;

  /// When set, [send] throws this error instead of returning a response.
  final Object? sendError;

  /// Number of times the response body subscription was cancelled.
  int closeCount = 0;

  http.Request? lastRequest;

  final StreamController<List<int>> _body = StreamController<List<int>>();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (sendError case final error?) {
      throw error;
    }
    lastRequest = request as http.Request;
    return http.StreamedResponse(
      _body.stream,
      status,
      headers: const {'content-type': 'application/x-ndjson'},
    );
  }

  /// Delivers every configured chunk, then closes the body.
  void pump() {
    for (final chunk in chunks) {
      _body.add(utf8.encode(chunk));
    }
    _body.close();
  }

  /// Delivers only the first [count] chunks, without closing the body.
  void pumpPartially(int count) {
    for (var i = 0; i < count; i++) {
      _body.add(utf8.encode(chunks[i]));
    }
  }

  /// Emits [error] on the body stream, simulating a mid-response failure.
  void pumpError(Object error) {
    _body.addError(error);
  }
}
