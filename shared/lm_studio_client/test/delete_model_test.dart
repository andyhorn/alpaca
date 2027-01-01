import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lm_studio_client/lm_studio_client.dart';

void main() {
  final baseUrl = Uri.parse('http://localhost:1234');

  group('deleteModel', () {
    test('deletes the model by key in the path', () async {
      late http.Request seen;
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((request) async {
          seen = request;
          return http.Response('{}', 200);
        }),
      );

      await client.deleteModel('qwen/qwen3.5-9b');

      expect(seen.method, 'DELETE');
      expect(seen.url.path, '/api/v1/models/qwen%2Fqwen3.5-9b');
      expect(seen.body, isEmpty);
    });

    test('treats a 404 as already gone', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response(
            '{"error":{"type":"model_not_found","message":"no such model"}}',
            404,
          ),
        ),
      );

      await expectLater(client.deleteModel('gone'), completes);
    });

    test('surfaces a server error as LmStudioApiException', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response(
            '{"error":{"type":"model_loaded","message":"model is loaded"}}',
            400,
          ),
        ),
      );

      await expectLater(
        client.deleteModel('qwen/qwen3.5-9b'),
        throwsA(
          isA<LmStudioApiException>().having(
            (e) => e.message,
            'message',
            'model is loaded',
          ),
        ),
      );
    });

    test('surfaces an error body on a 200', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response(
            '{"error":{"type":"model_loaded","message":"model is loaded"}}',
            200,
          ),
        ),
      );

      await expectLater(
        client.deleteModel('qwen/qwen3.5-9b'),
        throwsA(isA<LmStudioApiException>()),
      );
    });

    test('sends the token when one is supplied', () async {
      late http.Request seen;
      final client = LmStudioClient(
        baseUrl,
        tokenProvider: () async => 'secret',
        client: MockClient((request) async {
          seen = request;
          return http.Response('{}', 200);
        }),
      );

      await client.deleteModel('qwen/qwen3.5-9b');

      expect(seen.headers['Authorization'], 'Bearer secret');
    });
  });
}
