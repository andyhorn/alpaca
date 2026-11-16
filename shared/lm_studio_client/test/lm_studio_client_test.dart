import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:utils/utils.dart';

import 'support/fixtures.dart';
import 'support/streaming_client.dart';

void main() {
  final baseUrl = Uri.parse('http://localhost:1234');

  http.Response ok(String body) => http.Response(body, 200);

  group('listModels', () {
    test('calls GET /api/v1/models and parses the models', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/models');
          return ok(fixture('native_models.json'));
        }),
      );

      final models = await client.listModels();

      expect(models.map((m) => m.key), [
        'qwen/qwen3.5-9b',
        'prism-ml/bonsai-27b',
      ]);
    });

    test('a 404 says the server does not look like LM Studio', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => http.Response('Not Found', 404)),
      );

      await expectLater(
        client.listModels(),
        throwsA(
          isA<LmStudioApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having(
                (e) => e.message,
                'message',
                contains('did not answer like LM Studio'),
              ),
        ),
      );
    });

    test('malformed bytes in a 200 body are an API exception', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response.bytes(
            [0xff, 0xfe, 0xfd],
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );

      await expectLater(
        client.listModels(),
        throwsA(isA<LmStudioApiException>()),
      );
    });

    test('drops embedding models', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => ok(fixture('native_models.json'))),
      );

      final models = await client.listModels();

      expect(models.every((m) => m.type != 'embedding'), isTrue);
      expect(
        models.map((m) => m.key),
        isNot(contains('text-embedding-nomic-embed-text-v1.5')),
      );
    });

    test('keeps chat models whose type is not llm', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient(
          (_) async => ok(
            jsonEncode({
              'models': [
                {'key': 'google/gemma-4', 'type': 'vlm'},
                {'key': 'nomic-embed', 'type': 'embedding'},
              ],
            }),
          ),
        ),
      );

      final models = await client.listModels();

      expect(models.map((m) => m.key), ['google/gemma-4']);
    });

    test('lists loaded models first and keeps the rest in order', () async {
      Map<String, Object?> model(String key, {bool loaded = false}) => {
        'key': key,
        'type': 'llm',
        'loaded_instances': loaded
            ? [
                {'id': key},
              ]
            : <Object>[],
      };
      final client = LmStudioClient(
        baseUrl,
        client: MockClient(
          (_) async => ok(
            jsonEncode({
              'models': [
                model('a'),
                model('b', loaded: true),
                model('c'),
                model('d', loaded: true),
                model('e'),
              ],
            }),
          ),
        ),
      );

      final models = await client.listModels();

      expect(models.map((m) => m.key), ['b', 'd', 'a', 'c', 'e']);
    });

    test('returns an empty list when the server has no models', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => ok('{"models":[]}')),
      );

      expect(await client.listModels(), isEmpty);
    });

    test('honours a base path', () async {
      final client = LmStudioClient(
        Uri.parse('http://host/proxy/'),
        client: MockClient((request) async {
          expect(request.url.path, '/proxy/api/v1/models');
          return ok('{"models":[]}');
        }),
      );

      await client.listModels();
    });
  });

  group('authorization', () {
    test('sends a bearer token when the provider returns one', () async {
      late http.Request seen;
      final client = LmStudioClient(
        baseUrl,
        tokenProvider: () async => 'secret',
        client: MockClient((request) async {
          seen = request;
          return ok('{"models":[]}');
        }),
      );

      await client.listModels();

      expect(seen.headers['Authorization'], 'Bearer secret');
    });

    test('sends no header without a provider', () async {
      late http.Request seen;
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((request) async {
          seen = request;
          return ok('{"models":[]}');
        }),
      );

      await client.listModels();

      expect(seen.headers.containsKey('Authorization'), isFalse);
    });

    for (final token in <String?>[null, '']) {
      test(
        'sends no header when the provider returns ${token ?? 'null'}',
        () async {
          late http.Request seen;
          final client = LmStudioClient(
            baseUrl,
            tokenProvider: () async => token,
            client: MockClient((request) async {
              seen = request;
              return ok('{"models":[]}');
            }),
          );

          await client.listModels();

          expect(seen.headers.containsKey('Authorization'), isFalse);
        },
      );
    }

    test('asks the provider on every request', () async {
      final tokens = <String?>['one', 'two', null, 'four'];
      var calls = 0;
      final seen = <String?>[];
      final client = LmStudioClient(
        baseUrl,
        tokenProvider: () async => tokens[calls++],
        client: MockClient((request) async {
          seen.add(request.headers['Authorization']);
          return ok('{"models":[]}');
        }),
      );

      await client.listModels();
      await client.listModels();
      await client.listModels();
      await client.listModels();

      expect(calls, 4);
      expect(seen, ['Bearer one', 'Bearer two', null, 'Bearer four']);
    });

    test('asks the provider for load, unload and chat too', () async {
      var calls = 0;
      final mock = StreamingClient(chunks: const ['data: [DONE]\n\n']);
      final client = LmStudioClient(
        baseUrl,
        tokenProvider: () async {
          calls++;
          return 't$calls';
        },
        client: MockClient((request) async {
          expect(request.headers['Authorization'], startsWith('Bearer t'));
          return ok(fixture('load_response.json'));
        }),
      );
      final chatClient = LmStudioClient(
        baseUrl,
        tokenProvider: () async => 'chat-token',
        client: mock,
      );

      await client.loadModel('a');
      await client.unloadModel('a');
      mock.pump();
      await chatClient.chat(model: 'm', messages: const []).toList();

      expect(calls, 2);
      expect(mock.lastRequest?.headers['Authorization'], 'Bearer chat-token');
    });
  });

  group('loadModel', () {
    test('posts the model and context length to /api/v1/models/load', () async {
      late http.Request seen;
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((request) async {
          seen = request;
          return ok(fixture('load_response.json'));
        }),
      );

      final response = await client.loadModel(
        'qwen/qwen3.5-9b',
        contextLength: 8192,
      );

      expect(seen.method, 'POST');
      expect(seen.url.path, '/api/v1/models/load');
      expect(seen.headers['Content-Type'], contains('application/json'));
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body, {'model': 'qwen/qwen3.5-9b', 'context_length': 8192});
      expect(body.containsKey('parallel'), isFalse);
      expect(response.instanceId, 'qwen/qwen3.5-9b');
      expect(response.loadConfig?.contextLength, 8192);
    });

    test('omits context_length when none is given', () async {
      late http.Request seen;
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((request) async {
          seen = request;
          return ok(fixture('load_response.json'));
        }),
      );

      await client.loadModel('a');

      expect(jsonDecode(seen.body), {'model': 'a'});
    });

    test('surfaces load_not_found.json as LmStudioApiException', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response(fixture('load_not_found.json'), 404),
        ),
      );

      await expectLater(
        client.loadModel('nope/nope'),
        throwsA(
          isA<LmStudioApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having(
                (e) => e.message,
                'message',
                'Model nope/nope not found in downloaded models',
              ),
        ),
      );
    });

    test('waits for longTimeout, not requestTimeout', () async {
      final client = LmStudioClient(
        baseUrl,
        requestTimeout: const Duration(milliseconds: 10),
        longTimeout: const Duration(seconds: 2),
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          return ok(fixture('load_response.json'));
        }),
      );

      final response = await client.loadModel('a');

      expect(response.status, 'loaded');
    });

    test('times out after longTimeout', () async {
      final client = LmStudioClient(
        baseUrl,
        longTimeout: const Duration(milliseconds: 30),
        client: MockClient((_) => Completer<http.Response>().future),
      );

      await expectLater(
        client.loadModel('a'),
        throwsA(isA<LmStudioNetworkException>()),
      );
    });

    test('aborts the request when it times out', () async {
      final aborted = Completer<void>();
      final client = LmStudioClient(
        baseUrl,
        longTimeout: const Duration(milliseconds: 30),
        client: _AbortSpyClient(
          onRequest: (request) {
            request.abortTrigger?.then((_) => aborted.complete());
          },
        ),
      );

      await expectLater(
        client.loadModel('a'),
        throwsA(isA<LmStudioNetworkException>()),
      );
      await aborted.future.timeout(const Duration(seconds: 1));
    });
  });

  group('unloadModel', () {
    test('posts the instance id to /api/v1/models/unload', () async {
      late http.Request seen;
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((request) async {
          seen = request;
          return ok(fixture('unload_response.json'));
        }),
      );

      final response = await client.unloadModel('prism-ml/bonsai-27b');

      expect(seen.method, 'POST');
      expect(seen.url.path, '/api/v1/models/unload');
      expect(jsonDecode(seen.body), {'instance_id': 'prism-ml/bonsai-27b'});
      expect(response.instanceId, 'prism-ml/bonsai-27b');
    });

    test('surfaces an error body as LmStudioApiException', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response(
            '{"error":{"type":"model_not_found","message":"not loaded"}}',
            404,
          ),
        ),
      );

      await expectLater(
        client.unloadModel('x'),
        throwsA(
          isA<LmStudioApiException>().having(
            (e) => e.message,
            'message',
            'not loaded',
          ),
        ),
      );
    });
  });

  group('error shapes', () {
    Future<Object?> failWith(String body, {int status = 400}) async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => http.Response(body, status)),
      );
      try {
        await client.listModels();
      } catch (error) {
        return error;
      }
      return null;
    }

    test('{"error":"text"}', () async {
      final error = await failWith('{"error":"plain text"}');

      expect(error, isA<LmStudioApiException>());
      expect((error! as LmStudioApiException).message, 'plain text');
      expect((error as LmStudioApiException).statusCode, 400);
    });

    test('{"error":{"message":...}}', () async {
      final error = await failWith(fixture('no_models_loaded.json'));

      expect(error, isA<LmStudioApiException>());
      expect(
        (error! as LmStudioApiException).message,
        startsWith('No models loaded.'),
      );
    });

    test('falls back to a status message for a non-JSON body', () async {
      final error = await failWith('Bad Gateway', status: 502);

      expect(
        (error! as LmStudioApiException).message,
        'Request failed with status 502.',
      );
      expect((error as LmStudioApiException).statusCode, 502);
    });

    test('is a BackendApiException', () async {
      expect(await failWith('{"error":"x"}'), isA<BackendApiException>());
    });

    test('a top-level message with no error key', () async {
      final error = await failWith('{"message":"top level text"}');

      expect((error as LmStudioApiException).message, 'top level text');
    });
  });

  group('a 200 that is not a success', () {
    final bodies = <String, String>{
      'an error string': '{"error":"Unexpected endpoint or method."}',
      'an error object': '{"error":{"message":"nope"}}',
      'no models key': '{"data":[]}',
      'models of the wrong type': '{"models":"x"}',
      'a model entry of the wrong type': '{"models":[1]}',
      'a model without a key': '{"models":[{"type":"llm"}]}',
      'a non-JSON body': 'OK',
      'a JSON array': '[]',
      'an empty body': '',
    };

    for (final entry in bodies.entries) {
      test('listModels throws LmStudioApiException for ${entry.key}', () async {
        final client = LmStudioClient(
          baseUrl,
          client: MockClient((_) async => ok(entry.value)),
        );

        await expectLater(
          client.listModels(),
          throwsA(
            isA<LmStudioApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              200,
            ),
          ),
        );
      });
    }

    test('loadModel throws for an error body', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => ok('{"error":"nope"}')),
      );

      await expectLater(
        client.loadModel('a'),
        throwsA(
          isA<LmStudioApiException>().having(
            (e) => e.message,
            'message',
            'nope',
          ),
        ),
      );
    });

    test('loadModel throws for a body without an instance id', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => ok('{"status":"loaded"}')),
      );

      await expectLater(
        client.loadModel('a'),
        throwsA(isA<LmStudioApiException>()),
      );
    });

    test('unloadModel throws for a non-JSON body', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => ok('<html></html>')),
      );

      await expectLater(
        client.unloadModel('a'),
        throwsA(isA<LmStudioApiException>()),
      );
    });
  });

  group('network failures', () {
    test('a transport error becomes LmStudioNetworkException', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => throw http.ClientException('refused')),
      );

      await expectLater(
        client.listModels(),
        throwsA(
          isA<LmStudioNetworkException>().having(
            (e) => e.message,
            'message',
            contains('http://localhost:1234'),
          ),
        ),
      );
    });

    test('a slow one-shot call times out after requestTimeout', () async {
      final client = LmStudioClient(
        baseUrl,
        requestTimeout: const Duration(milliseconds: 30),
        client: MockClient((_) => Completer<http.Response>().future),
      );

      await expectLater(
        client.listModels(),
        throwsA(
          isA<LmStudioNetworkException>().having(
            (e) => e.message,
            'message',
            contains('did not respond'),
          ),
        ),
      );
    });

    test('guidance is neutral LM Studio copy', () {
      final error = LmStudioNetworkException('x');

      expect(error.guidance, contains('LM Studio'));
      expect(error.guidance, isNot(contains('Ollama')));
      expect(error, isA<BackendNetworkException>());
    });

    test('the hint is appended to message and guidance', () async {
      const hint = 'Turn on Enable CORS.';
      final client = LmStudioClient(
        baseUrl,
        unreachableHint: hint,
        client: MockClient((_) async => throw http.ClientException('x')),
      );

      Object? caught;
      try {
        await client.listModels();
      } catch (error) {
        caught = error;
      }

      final error = caught! as LmStudioNetworkException;
      expect(error.message, endsWith(hint));
      expect(error.guidance, endsWith(hint));
    });

    test('the hint is also applied on timeout', () async {
      final client = LmStudioClient(
        baseUrl,
        unreachableHint: 'hint',
        requestTimeout: const Duration(milliseconds: 10),
        client: MockClient((_) => Completer<http.Response>().future),
      );

      await expectLater(
        client.listModels(),
        throwsA(
          isA<LmStudioNetworkException>().having(
            (e) => e.guidance,
            'guidance',
            endsWith('hint'),
          ),
        ),
      );
    });

    test('there is no hint text without unreachableHint', () {
      final error = LmStudioNetworkException('Failed.');

      expect(error.message, 'Failed.');
      expect(error.guidance, endsWith('is correct.'));
    });
  });

  group('chat', () {
    Future<List<LmStudioChatEvent>> run(
      StreamingClient mock, {
      LmStudioClient? client,
    }) {
      final stream = (client ?? LmStudioClient(baseUrl, client: mock)).chat(
        model: 'qwen/qwen3.5-9b',
        messages: const [ChatMessageDto(role: 'user', content: 'hi')],
      );
      final events = stream.toList();
      mock.pump();
      return events;
    }

    Future<Object?> failure(Stream<LmStudioChatEvent> stream) async {
      try {
        await stream.toList();
      } catch (error) {
        return error;
      }
      return null;
    }

    test('posts a streaming request to /v1/chat/completions', () async {
      final mock = StreamingClient(chunks: const ['data: [DONE]\n\n']);
      final client = LmStudioClient(baseUrl, client: mock);

      final future = client
          .chat(
            model: 'm',
            messages: const [ChatMessageDto(role: 'user', content: 'hi')],
            tools: const [ToolDto(function: ToolFunctionDto(name: 'f'))],
          )
          .toList();
      mock.pump();
      await future;

      final request = mock.lastRequest!;
      expect(request.method, 'POST');
      expect(request.url.path, '/v1/chat/completions');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['stream'], isTrue);
      expect(body['model'], 'm');
      expect(body['tools'], hasLength(1));
      expect(body['stream_options'], {'include_usage': true});
    });

    test('emits content and the served model (sse_content.txt)', () async {
      final events = await run(
        StreamingClient(chunks: [fixture('sse_content.txt')]),
      );

      final content = events.map((e) => e.content ?? '').join();
      final reasoning = events.map((e) => e.reasoning ?? '').join();
      expect(content, '\n\nhello there');
      expect(reasoning, 'Thinking Process');
      expect(events.first.model, 'qwen/qwen3.5-9b');
      expect(
        events.map((e) => e.finishReason).whereType<String>().single,
        'stop',
      );
      expect(events.last.usage, isNotNull);
      expect(events.every((e) => e.toolCalls.isEmpty), isTrue);
    });

    test('maps reasoning_content apart from content', () async {
      final events = await run(
        StreamingClient(chunks: [fixture('sse_reasoning_usage.txt')]),
      );

      expect(events.where((e) => e.content != null), isEmpty);
      expect(
        events.map((e) => e.reasoning).whereType<String>().join(),
        'Thinking Process but ex',
      );
      expect(
        events.map((e) => e.finishReason).whereType<String>().single,
        'length',
      );
    });

    test('tolerates a usage chunk with empty choices', () async {
      final events = await run(
        StreamingClient(chunks: [fixture('sse_reasoning_usage.txt')]),
      );

      expect(events, isNotEmpty);
    });

    test('turns a trailing usage chunk into a usage-only event', () async {
      final events = await run(
        StreamingClient(chunks: [fixture('sse_reasoning_usage.txt')]),
      );

      final withUsage = events.where((e) => e.usage != null).toList();
      expect(withUsage, hasLength(1));
      expect(events.last, same(withUsage.single));
      expect(events.last.usage?.promptTokens, 24);
      expect(events.last.usage?.completionTokens, 119);
      expect(events.last.finishReason, isNull);
      expect(events.last.content, isNull);
      expect(events.last.model, 'qwen/qwen3.5-9b');
    });

    test('puts usage on the finish event when the chunk has both', () async {
      final events = await run(
        StreamingClient(
          chunks: const [
            'data: {"model":"m","choices":[{"delta":{"content":"a"}}]}\n\n',
            'data: {"model":"m","choices":[{"delta":{},'
                '"finish_reason":"stop"}],'
                '"usage":{"prompt_tokens":5,"completion_tokens":7}}\n\n',
            'data: [DONE]\n\n',
          ],
        ),
      );

      expect(events, hasLength(2));
      expect(events.last.finishReason, 'stop');
      expect(events.last.usage?.promptTokens, 5);
      expect(events.last.usage?.completionTokens, 7);
    });

    test('ignores a null usage field', () async {
      final events = await run(
        StreamingClient(
          chunks: const [
            'data: {"model":"m","choices":[{"delta":{"content":"a"}}],'
                '"usage":null}\n\n',
            'data: [DONE]\n\n',
          ],
        ),
      );

      expect(events.single.content, 'a');
      expect(events.single.usage, isNull);
    });

    test(
      'assembles fragmented tool calls by index (sse_tool_call.txt)',
      () async {
        final events = await run(
          StreamingClient(chunks: [fixture('sse_tool_call.txt')]),
        );

        final withCalls = events.where((e) => e.toolCalls.isNotEmpty).toList();
        expect(withCalls, hasLength(1));
        expect(events.last, same(withCalls.single));
        expect(events.last.finishReason, 'tool_calls');
        final call = withCalls.single.toolCalls.single;
        expect(call.id, '875154769');
        expect(call.type, 'function');
        expect(call.function.name, 'get_weather');
        expect(call.function.arguments, '{"city":"Paris"}');
      },
    );

    test('never emits tool call fragments before finish_reason', () async {
      final pieces = fixture('sse_tool_call.txt')
          .split('\n\n')
          .map((piece) => '$piece\n\n')
          .toList();
      final mock = StreamingClient(chunks: pieces);
      final client = LmStudioClient(baseUrl, client: mock);
      final events = <LmStudioChatEvent>[];
      final subscription = client
          .chat(model: 'm', messages: const [])
          .listen(events.add);

      mock.pumpPartially(2);
      await flush();

      expect(events, isEmpty);
      await subscription.cancel();
    });

    test('keeps several tool calls apart and in index order', () async {
      String data(Map<String, Object?> delta, {String? finish}) =>
          'data: ${jsonEncode({
            'model': 'm',
            'choices': [
              {'index': 0, 'delta': delta, 'finish_reason': finish},
            ],
          })}\n\n';
      Map<String, Object?> call(
        int index, {
        String? id,
        String? name,
        String? args,
      }) => {
        'index': index,
        'id': ?id,
        'function': {'name': ?name, 'arguments': ?args},
      };
      final events = await run(
        StreamingClient(
          chunks: [
            data({
              'tool_calls': [call(1, id: 'b', name: 'two', args: '{"x"')],
            }),
            data({
              'tool_calls': [call(0, id: 'a', name: 'one', args: '{}')],
            }),
            data({
              'tool_calls': [call(1, args: ':1}')],
            }),
            data(const {}, finish: 'tool_calls'),
          ],
        ),
      );

      final calls = events.last.toolCalls;
      expect(calls.map((c) => c.id), ['a', 'b']);
      expect(calls.map((c) => c.function.name), ['one', 'two']);
      expect(calls.map((c) => c.function.arguments), ['{}', '{"x":1}']);
    });

    test('surfaces event: error after a 200 as LmStudioApiException', () async {
      final mock = StreamingClient(chunks: [fixture('sse_error_event.txt')]);
      final client = LmStudioClient(baseUrl, client: mock);

      final result = failure(client.chat(model: 'm', messages: const []));
      mock.pump();
      final error = await result;

      expect(error, isA<LmStudioApiException>());
      expect(
        (error! as LmStudioApiException).message,
        startsWith('The number of tokens to keep'),
      );
      expect((error as LmStudioApiException).statusCode, 200);
    });

    test('keeps events that arrived before a failure after the 200', () async {
      final mock = StreamingClient(
        chunks: [
          'data: {"model":"m","choices":[{"delta":{"content":"Hi"}}]}\n\n',
          fixture('sse_error_event.txt'),
        ],
      );
      final client = LmStudioClient(baseUrl, client: mock);
      final events = <LmStudioChatEvent>[];
      final errors = <Object>[];
      client
          .chat(model: 'm', messages: const [])
          .listen(events.add, onError: errors.add);

      mock.pump();
      await flush();

      expect(events.single.content, 'Hi');
      expect(errors.single, isA<LmStudioApiException>());
    });

    test('an error body without an event name is also an error', () async {
      final mock = StreamingClient(
        chunks: const ['data: {"error":{"message":"boom"}}\n\n'],
      );
      final client = LmStudioClient(baseUrl, client: mock);

      final result = failure(client.chat(model: 'm', messages: const []));
      mock.pump();

      final error = await result;

      expect((error! as LmStudioApiException).message, 'boom');
    });

    test('a connection lost mid-stream is a network exception', () async {
      final mock = StreamingClient(chunks: const []);
      final client = LmStudioClient(baseUrl, client: mock);

      final result = failure(client.chat(model: 'm', messages: const []));
      await flush();
      mock.pumpError(http.ClientException('reset'));

      expect(await result, isA<LmStudioNetworkException>());
    });

    test('malformed JSON in a chunk is an API exception', () async {
      final mock = StreamingClient(chunks: const ['data: {oops\n\n']);
      final client = LmStudioClient(baseUrl, client: mock);

      final result = failure(client.chat(model: 'm', messages: const []));
      mock.pump();

      expect(await result, isA<LmStudioApiException>());
    });

    const wrongShapes = {
      'a choice that is not a map': 'data: {"choices":[1]}\n\n',
      'content that is not a string':
          'data: {"choices":[{"delta":{"content":5}}]}\n\n',
      'a tool call that is not a map':
          'data: {"choices":[{"delta":{"tool_calls":[1]}}]}\n\n',
    };

    for (final MapEntry(key: name, value: chunk) in wrongShapes.entries) {
      test('$name is an API exception', () async {
        final mock = StreamingClient(chunks: [chunk]);
        final client = LmStudioClient(baseUrl, client: mock);

        final result = failure(client.chat(model: 'm', messages: const []));
        mock.pump();

        expect(await result, isA<LmStudioApiException>());
      });
    }

    const notSse = {
      'an empty body': '',
      'an HTML page': '<html>hello</html>',
      'an error body': '{"error":"Unexpected endpoint"}',
    };

    for (final MapEntry(key: name, value: body) in notSse.entries) {
      test('a 200 with $name fails instead of ending empty', () async {
        final mock = StreamingClient(chunks: [body]);
        final client = LmStudioClient(baseUrl, client: mock);

        final result = failure(client.chat(model: 'm', messages: const []));
        mock.pump();

        expect(await result, isA<LmStudioApiException>());
      });
    }

    test('drops tool calls that never reached a finish reason', () async {
      final mock = StreamingClient(
        chunks: const [
          'data: {"model":"m","choices":[{"delta":{"content":"a"}}]}\n\n',
          'data: {"choices":[{"delta":{"tool_calls":[{"index":0,"id":"c",'
              '"function":{"name":"f","arguments":"{"}}]}}]}\n\n',
          'data: [DONE]\n\n',
        ],
      );

      final events = await run(mock);

      expect(events.single.content, 'a');
      expect(events.single.toolCalls, isEmpty);
    });

    test('a non-200 status surfaces the error body', () async {
      final mock = StreamingClient(
        chunks: [fixture('no_models_loaded.json')],
        status: 400,
      );
      final client = LmStudioClient(baseUrl, client: mock);

      final result = failure(client.chat(model: 'm', messages: const []));
      mock.pump();
      final error = await result;

      expect(error, isA<LmStudioApiException>());
      expect((error! as LmStudioApiException).statusCode, 400);
      expect(
        (error as LmStudioApiException).message,
        startsWith('No models loaded.'),
      );
    });

    test('a send failure is a network exception with the hint', () async {
      final mock = StreamingClient(
        chunks: const [],
        sendError: http.ClientException('refused'),
      );
      final client = LmStudioClient(
        baseUrl,
        unreachableHint: 'Enable CORS.',
        client: mock,
      );

      final error = await failure(client.chat(model: 'm', messages: const []));

      expect(error, isA<LmStudioNetworkException>());
      expect(
        (error! as LmStudioNetworkException).guidance,
        endsWith('Enable CORS.'),
      );
    });

    test('handles chunks split across reads', () async {
      final text = fixture('sse_content.txt');
      final pieces = [
        for (var i = 0; i < text.length; i += 13)
          text.substring(i, i + 13 > text.length ? text.length : i + 13),
      ];
      final events = await run(StreamingClient(chunks: pieces));

      expect(events.map((e) => e.content ?? '').join(), '\n\nhello there');
    });

    test('handles CRLF line endings', () async {
      final text = fixture('sse_content.txt').replaceAll('\n', '\r\n');
      final events = await run(StreamingClient(chunks: [text]));

      expect(events.map((e) => e.content ?? '').join(), '\n\nhello there');
      expect(
        events.map((e) => e.finishReason).whereType<String>().single,
        'stop',
      );
      expect(events.last.usage, isNotNull);
    });

    test('fails when the stream closes without an end marker', () async {
      final mock = StreamingClient(
        chunks: const [
          'data: {"model":"m","choices":[{"delta":{"content":"a"}}]}\n\n',
        ],
      );
      final client = LmStudioClient(baseUrl, client: mock);
      final events = <LmStudioChatEvent>[];
      final errors = <Object>[];
      final done = Completer<void>();
      client
          .chat(model: 'm', messages: const [])
          .listen(events.add, onError: errors.add, onDone: done.complete);
      mock.pump();
      await done.future;

      expect(events.single.content, 'a');
      expect(errors.single, isA<LmStudioApiException>());
      expect(
        (errors.single as LmStudioApiException).message,
        contains('ended early'),
      );
    });

    test('completes on [DONE] alone, without a finish reason', () async {
      final events = await run(
        StreamingClient(
          chunks: const [
            'data: {"model":"m","choices":[{"delta":{"content":"a"}}]}\n\n',
            'data: [DONE]\n\n',
          ],
        ),
      );

      expect(events.single.content, 'a');
    });

    test('completes on a finish reason alone, without [DONE]', () async {
      final events = await run(
        StreamingClient(
          chunks: const [
            'data: {"model":"m","choices":[{"delta":{"content":"a"}}]}\n\n',
            'data: {"model":"m","choices":[{"delta":{},'
                '"finish_reason":"stop"}]}\n\n',
          ],
        ),
      );

      expect(events.last.finishReason, 'stop');
    });

    test('cancelling the stream closes the request', () async {
      final mock = StreamingClient(
        chunks: [
          'data: {"model":"m","choices":[{"delta":{"content":"a"}}]}\n\n',
          'data: {"model":"m","choices":[{"delta":{"content":"b"}}]}\n\n',
        ],
      );
      final client = LmStudioClient(baseUrl, client: mock);
      final events = <LmStudioChatEvent>[];
      final subscription = client
          .chat(model: 'm', messages: const [])
          .listen(events.add);
      mock.pumpPartially(1);
      await flush();
      expect(events, hasLength(1));

      await subscription.cancel();

      expect(mock.closeCount, 1);
    });

    test('abort trigger fires on cancel', () async {
      final aborted = Completer<void>();
      final client = LmStudioClient(
        baseUrl,
        client: _AbortSpyClient(
          onRequest: (request) {
            request.abortTrigger?.then((_) => aborted.complete());
          },
        ),
      );

      final subscription = client
          .chat(model: 'm', messages: const [])
          .listen((_) {});
      await flush();
      await subscription.cancel();

      await aborted.future.timeout(const Duration(seconds: 1));
    });

    test('times out when no first chunk arrives within longTimeout', () async {
      final mock = StreamingClient(chunks: const []);
      final client = LmStudioClient(
        baseUrl,
        longTimeout: const Duration(milliseconds: 30),
        client: mock,
      );

      final error = await failure(client.chat(model: 'm', messages: const []));

      expect(error, isA<LmStudioNetworkException>());
      expect(mock.closeCount, 1);
    });

    test('does not apply the deadline once the first chunk arrived', () async {
      final mock = StreamingClient(
        chunks: [
          'data: {"model":"m","choices":[{"delta":{"content":"a"}}]}\n\n',
          'data: {"model":"m","choices":[{"delta":{"content":"b"}}]}\n\n',
          'data: [DONE]\n\n',
        ],
      );
      final client = LmStudioClient(
        baseUrl,
        longTimeout: const Duration(milliseconds: 40),
        client: mock,
      );
      final events = <LmStudioChatEvent>[];
      final done = Completer<void>();
      client
          .chat(model: 'm', messages: const [])
          .listen(events.add, onDone: done.complete);

      mock.pumpPartially(1);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      mock.pumpRest(1);
      await done.future;

      expect(events, hasLength(2));
    });

    test('a non-200 chat does not wait for longTimeout', () async {
      final mock = StreamingClient(
        chunks: const ['{"error":"x"}'],
        status: 500,
      );
      final client = LmStudioClient(baseUrl, client: mock);

      final result = failure(client.chat(model: 'm', messages: const []));
      mock.pump();

      expect(await result, isA<LmStudioApiException>());
    });
  });
}

class _AbortSpyClient extends http.BaseClient {
  _AbortSpyClient({required this.onRequest});

  final void Function(http.Abortable request) onRequest;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    onRequest(request as http.Abortable);
    return Completer<http.StreamedResponse>().future;
  }
}
