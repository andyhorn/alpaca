import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:utils/utils.dart';

import 'support/fixtures.dart';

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

      expect(models.every((m) => m.type == 'llm'), isTrue);
      expect(
        models.map((m) => m.key),
        isNot(contains('text-embedding-nomic-embed-text-v1.5')),
      );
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

    for (final status in [401, 403]) {
      test('a $status maps to the token rejected message', () async {
        final client = LmStudioClient(
          baseUrl,
          tokenProvider: () async => 'secret',
          client: MockClient(
            (_) async => http.Response('{"error":"nope"}', status),
          ),
        );

        await expectLater(
          client.listModels(),
          throwsA(
            isA<LmStudioAuthException>()
                .having((e) => e.statusCode, 'statusCode', status)
                .having((e) => e.tokenSent, 'tokenSent', isTrue)
                .having(
                  (e) => e.message,
                  'message',
                  'LM Studio rejected the token. Check it in Developers → '
                      'Server Settings → Manage Tokens.',
                ),
          ),
        );
      });
    }

    test('a 401 with no token says a token is required', () async {
      final body = fixture('unauthorized_no_token.json');
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final error = decoded['error'] as Map<String, dynamic>;
      final bodyMessage = error['message'] as String;
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => http.Response(body, 401)),
      );

      await expectLater(
        client.listModels(),
        throwsA(
          isA<LmStudioAuthException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.tokenSent, 'tokenSent', isFalse)
              .having(
                (e) => e.message,
                'message',
                'This server requires an API token. Add one on the Servers '
                    'screen.',
              )
              .having(
                (e) => describeBackendError(e),
                'rendered',
                allOf(
                  isNot(contains(bodyMessage)),
                  isNot(contains('LM_API_TOKEN')),
                ),
              ),
        ),
      );
    });

    test('a 401 with a token never shows the response message', () async {
      const body =
          '{"error":{"type":"invalid_request","code":"invalid_api_key",'
          '"message":"Malformed LM Studio API token provided: abc******. '
          'Ensure you are using a valid token."}}';
      final client = LmStudioClient(
        baseUrl,
        tokenProvider: () async => 'abc',
        client: MockClient((_) async => http.Response(body, 401)),
      );

      await expectLater(
        client.listModels(),
        throwsA(
          isA<LmStudioAuthException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.tokenSent, 'tokenSent', isTrue)
              .having(
                (e) => e.message,
                'message',
                'LM Studio rejected the token. Check it in Developers → '
                    'Server Settings → Manage Tokens.',
              )
              .having(
                (e) => describeBackendError(e),
                'rendered',
                isNot(contains('abc')),
              ),
        ),
      );
    });

    test('a 403 with no token says a token is required', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => http.Response('{}', 403)),
      );

      await expectLater(
        client.listModels(),
        throwsA(
          isA<LmStudioAuthException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.tokenSent, 'tokenSent', isFalse)
              .having(
                (e) => e.message,
                'message',
                LmStudioAuthException.requiredMessage,
              ),
        ),
      );
    });

    test('an empty token counts as no token', () async {
      final client = LmStudioClient(
        baseUrl,
        tokenProvider: () async => '',
        client: MockClient(
          (_) async =>
              http.Response(fixture('unauthorized_no_token.json'), 401),
        ),
      );

      await expectLater(
        client.listModels(),
        throwsA(
          isA<LmStudioAuthException>()
              .having((e) => e.tokenSent, 'tokenSent', isFalse)
              .having((e) => e.statusCode, 'statusCode', 401)
              .having(
                (e) => e.message,
                'message',
                LmStudioAuthException.requiredMessage,
              ),
        ),
      );
    });

    for (final status in [200, 400, 500]) {
      test('an invalid_api_key body at $status is an auth error', () async {
        const body =
            '{"error":{"type":"invalid_request","code":"invalid_api_key",'
            '"message":"Malformed LM Studio API token provided: abc******."}}';
        final client = LmStudioClient(
          baseUrl,
          tokenProvider: () async => 'abc',
          client: MockClient((_) async => http.Response(body, status)),
        );

        await expectLater(
          client.listModels(),
          throwsA(
            isA<LmStudioAuthException>()
                .having((e) => e.statusCode, 'statusCode', status)
                .having((e) => e.tokenSent, 'tokenSent', isTrue)
                .having(
                  (e) => e.message,
                  'message',
                  LmStudioAuthException.rejectedMessage,
                ),
          ),
        );
      });
    }

    group('a job-shaped invalid_api_key body', () {
      const body =
          '{"status":"failed","error":{"code":"invalid_api_key",'
          '"message":"Malformed LM Studio API token provided: abc******."}}';

      LmStudioClient clientAnswering(int status) => LmStudioClient(
        baseUrl,
        tokenProvider: () async => 'abc',
        client: MockClient((_) async => http.Response(body, status)),
      );

      final isRejected = isA<LmStudioAuthException>()
          .having((e) => e.tokenSent, 'tokenSent', isTrue)
          .having(
            (e) => e.message,
            'message',
            LmStudioAuthException.rejectedMessage,
          );

      test('is an auth error at 400 from a download endpoint', () async {
        await expectLater(
          clientAnswering(400).downloadStatus('job_1'),
          throwsA(isRejected),
        );
      });

      test('is an auth error at 200 from a non-download endpoint', () async {
        await expectLater(
          clientAnswering(200).listModels(),
          throwsA(isRejected),
        );
      });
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

    test('asks the provider for load and unload too', () async {
      var calls = 0;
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

      await client.loadModel('a');
      await client.unloadModel('a');

      expect(calls, 2);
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

      expect(
        error.guidance,
        'Could not reach the LM Studio server. Check that it is running '
        'and that the server URL in settings is correct.',
      );
      expect(error, isA<BackendNetworkException>());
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
