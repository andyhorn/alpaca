import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ollama_client/ollama_client.dart';

OllamaClient _clientAnswering(String body) {
  final client = MockClient((_) async => http.Response(body, 200));
  return OllamaClient(Uri.parse('http://localhost:1234'), client: client);
}

void main() {
  group('getVersion on a 200 without a usable version', () {
    const bodies = {
      'the error body LM Studio sends': '{"error":"Unexpected endpoint"}',
      'a non-JSON body': '<html>not json</html>',
      'an empty body': '',
      'a non-map body': '["0.40.11"]',
      'a missing version': '{"name":"something"}',
      'a null version': '{"version":null}',
      'a non-string version': '{"version":42}',
      'an empty version': '{"version":""}',
    };

    for (final MapEntry(key: name, value: body) in bodies.entries) {
      test('throws a readable OllamaApiException for $name', () async {
        await expectLater(
          _clientAnswering(body).getVersion(),
          throwsA(
            isA<OllamaApiException>().having(
              (error) => error.message,
              'message',
              contains('did not answer like Ollama'),
            ),
          ),
        );
      });
    }
  });

  test('getVersion still returns a real version', () async {
    final version = await _clientAnswering('{"version":"0.40.11"}')
        .getVersion();

    expect(version.version, '0.40.11');
  });
}
