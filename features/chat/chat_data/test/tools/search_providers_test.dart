import 'dart:async';
import 'dart:convert';

import 'package:chat_data/src/tools/brave_search_provider.dart';
import 'package:chat_data/src/tools/exa_search_provider.dart';
import 'package:chat_data/src/tools/search_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _TimeoutClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw TimeoutException('timed out');
  }
}

MockClient _respond(
  int status,
  String body, {
  void Function(http.Request request)? onRequest,
}) {
  return MockClient((request) async {
    onRequest?.call(request);
    return http.Response(body, status);
  });
}

Matcher _searchError(String fragment) => throwsA(
  isA<SearchException>().having(
    (e) => e.message,
    'message',
    allOf(contains(fragment), isNot(contains('secret-key'))),
  ),
);

void main() {
  group('ExaSearchProvider', () {
    test('posts the exact request and parses highlights', () async {
      late http.Request seen;
      final provider = ExaSearchProvider(
        apiKey: 'secret-key',
        client: _respond(
          200,
          jsonEncode({
            'results': [
              {
                'title': 'One',
                'url': 'https://one.test',
                'highlights': ['a', 'b', 'c'],
              },
              {
                'title': 'Two',
                'url': 'https://two.test',
                'text': 'x' * 400,
              },
            ],
          }),
          onRequest: (request) => seen = request,
        ),
      );

      final results = await provider.search('dart http', count: 3);

      expect(seen.method, 'POST');
      expect(seen.url.toString(), 'https://api.exa.ai/search');
      expect(seen.headers['Content-Type'], startsWith('application/json'));
      expect(seen.headers['x-api-key'], 'secret-key');
      expect(jsonDecode(seen.body), {
        'query': 'dart http',
        'numResults': 3,
        'contents': {'highlights': true},
      });
      expect(results, hasLength(2));
      expect(results[0].title, 'One');
      expect(results[0].url, 'https://one.test');
      expect(results[0].snippet, 'a … b');
      expect(results[1].snippet, '${'x' * 300}…');
    });

    test('maps failures to SearchException without the key', () async {
      Future<void> run(MockClient client) =>
          ExaSearchProvider(apiKey: 'secret-key', client: client)
              .search('q', count: 1);

      await expectLater(run(_respond(401, '')), _searchError('rejected'));
      await expectLater(run(_respond(403, '')), _searchError('rejected'));
      await expectLater(run(_respond(429, '')), _searchError('rate limit'));
      await expectLater(run(_respond(500, '')), _searchError('HTTP 500'));
      await expectLater(run(_respond(200, 'nope')), _searchError('malformed'));
      await expectLater(
        run(_respond(200, '{"other":1}')),
        _searchError('malformed'),
      );
      await expectLater(
        ExaSearchProvider(apiKey: 'secret-key', client: _TimeoutClient())
            .search('q', count: 1),
        _searchError('timed out'),
      );
    });
  });

  group('BraveSearchProvider', () {
    test('gets the exact request and strips HTML', () async {
      late http.Request seen;
      final provider = BraveSearchProvider(
        apiKey: 'secret-key',
        client: _respond(
          200,
          jsonEncode({
            'web': {
              'results': [
                {
                  'title': 'One',
                  'url': 'https://one.test',
                  'description': 'A <strong>bold</strong> claim',
                },
              ],
            },
          }),
          onRequest: (request) => seen = request,
        ),
      );

      final results = await provider.search('dart & flutter', count: 50);

      expect(seen.method, 'GET');
      expect(seen.url.origin, 'https://api.search.brave.com');
      expect(seen.url.path, '/res/v1/web/search');
      expect(seen.url.queryParameters, {'q': 'dart & flutter', 'count': '20'});
      expect(seen.headers['X-Subscription-Token'], 'secret-key');
      expect(seen.headers['Accept'], 'application/json');
      expect(results.single.snippet, 'A bold claim');
      expect(results.single.title, 'One');
    });

    test('a missing web section is an empty list', () async {
      final provider = BraveSearchProvider(
        apiKey: 'secret-key',
        client: _respond(200, '{}'),
      );

      expect(await provider.search('q', count: 5), isEmpty);
    });

    test('maps failures to SearchException without the key', () async {
      Future<void> run(MockClient client) =>
          BraveSearchProvider(apiKey: 'secret-key', client: client)
              .search('q', count: 1);

      await expectLater(run(_respond(401, '')), _searchError('rejected'));
      await expectLater(run(_respond(429, '')), _searchError('rate limit'));
      await expectLater(run(_respond(200, '{')), _searchError('malformed'));
      await expectLater(
        BraveSearchProvider(apiKey: 'secret-key', client: _TimeoutClient())
            .search('q', count: 1),
        _searchError('timed out'),
      );
    });
  });
}
