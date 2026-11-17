import 'dart:async';
import 'dart:convert';

import 'package:chat_data/src/tools/web_fetch_tool.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A client whose requests always time out.
class _TimeoutClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw TimeoutException('timed out');
  }
}

void main() {
  group('WebFetchTool', () {
    test('exposes the function spec the model advertises', () {
      final tool = WebFetchTool();

      expect(tool.name, equals('web_fetch'));
      expect(tool.parameters['type'], equals('object'));
      expect(
        (tool.parameters['properties']! as Map<String, Object?>)
            .containsKey('url'),
        isTrue,
      );
    });

    test('fetches a url and returns its json body as-is', () async {
      final client = MockClient(
        (request) async => http.Response('{"hello":"world"}', 200),
      );
      final tool = WebFetchTool(client: client);

      final result = await tool.execute({'url': 'https://example.com/data'});

      expect(result.success, isTrue);
      expect(result.content, equals('{"hello":"world"}'));
    });

    test('strips html down to readable text', () async {
      final client = MockClient(
        (request) async => http.Response(
          '<html><head><style>body{}</style></head>'
          '<body><h1>Hello&nbsp;world</h1>'
          '<!-- hidden --><p>Second &amp; third</p></body></html>',
          200,
        ),
      );
      final tool = WebFetchTool(client: client);

      final result = await tool.execute({'url': 'https://example.com'});

      expect(result.success, isTrue);
      expect(result.content, contains('Hello world'));
      expect(result.content, contains('Second & third'));
      expect(result.content, isNot(contains('<h1>')));
      expect(result.content, isNot(contains('body{}')));
    });

    test('truncates very large pages', () async {
      final client = MockClient(
        (request) async => http.Response('x' * 20000, 200),
      );
      final tool = WebFetchTool(client: client);

      final result = await tool.execute({'url': 'https://example.com'});

      expect(result.content.length, lessThan(20000));
      expect(result.content, contains('truncated'));
    });

    test('reports non-2xx responses as failures', () async {
      final client = MockClient(
        (request) async => http.Response('nope', 404),
      );
      final tool = WebFetchTool(client: client);

      final result = await tool.execute({'url': 'https://example.com/gone'});

      expect(result.success, isFalse);
      expect(result.content, contains('404'));
    });

    test('reports transport failures as failures', () async {
      final client = MockClient(
        (request) async => throw http.ClientException('refused'),
      );
      final tool = WebFetchTool(client: client);

      final result = await tool.execute({'url': 'https://example.com'});

      expect(result.success, isFalse);
      expect(result.content, contains('failed'));
    });

    test('explains a browser-blocked fetch when no proxy is set', () async {
      final client = MockClient(
        (request) async => throw http.ClientException('Failed to fetch'),
      );
      final tool = WebFetchTool(client: client, isWeb: true);

      final result = await tool.execute({'url': 'https://example.com'});

      expect(result.success, isFalse);
      expect(result.content, contains('CORS'));
      expect(result.content, contains('proxy'));
    });

    test('does not blame CORS when a proxy is configured', () async {
      final client = MockClient(
        (request) async => throw http.ClientException('Failed to fetch'),
      );
      final tool = WebFetchTool(
        client: client,
        isWeb: true,
        proxyTemplate: 'http://localhost:8787/?url={url}',
      );

      final result = await tool.execute({'url': 'https://example.com'});

      expect(result.success, isFalse);
      expect(result.content, isNot(contains('CORS')));
    });

    test('does not blame CORS outside the browser', () async {
      final client = MockClient(
        (request) async => throw http.ClientException('Failed to fetch'),
      );
      final tool = WebFetchTool(client: client, isWeb: false);

      final result = await tool.execute({'url': 'https://example.com'});

      expect(result.success, isFalse);
      expect(result.content, isNot(contains('CORS')));
    });

    test('reports a timeout as a failure', () async {
      final tool = WebFetchTool(client: _TimeoutClient());

      final result = await tool.execute({'url': 'https://example.com/slow'});

      expect(result.success, isFalse);
      expect(result.content, contains('timed out'));
    });

    test('routes the fetch through a configured proxy template', () async {
      Uri? requested;
      final client = MockClient((request) async {
        requested = request.url;
        return http.Response('{"ok":true}', 200);
      });
      final tool = WebFetchTool(
        client: client,
        proxyTemplate: 'http://localhost:8787/?url={url}',
      );

      final result = await tool.execute({'url': 'https://example.com/a?b=c'});

      expect(result.success, isTrue);
      expect(requested, isNotNull);
      expect(requested!.host, equals('localhost'));
      expect(
        requested!.queryParameters['url'],
        equals('https://example.com/a?b=c'),
      );
    });

    test('fails without a request when the proxy template lacks {url}',
        () async {
      var requested = false;
      final client = MockClient((request) async {
        requested = true;
        return http.Response('', 200);
      });
      final tool = WebFetchTool(
        client: client,
        proxyTemplate: 'http://localhost:8787/',
      );

      final result = await tool.execute({'url': 'https://example.com'});

      expect(result.success, isFalse);
      expect(requested, isFalse);
    });

    test('rejects a missing or malformed url without any request', () async {
      var requested = false;
      final client = MockClient((request) async {
        requested = true;
        return http.Response('', 200);
      });
      final tool = WebFetchTool(client: client);

      final missing = await tool.execute(const {});
      final malformed = await tool.execute({'url': 'not a url'});

      expect(missing.success, isFalse);
      expect(malformed.success, isFalse);
      expect(requested, isFalse);
    });

    test('decodes utf-8 bodies', () async {
      final client = MockClient(
        (request) async => http.Response.bytes(
          utf8.encode('<p>Café ☕</p>'),
          200,
        ),
      );
      final tool = WebFetchTool(client: client);

      final result = await tool.execute({'url': 'https://example.com'});

      expect(result.content, contains('Café ☕'));
    });
  });
}
