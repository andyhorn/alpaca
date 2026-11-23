import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hugging_face_client/hugging_face_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:utils/utils.dart';

/// Captured from huggingface.co on 2026-11-15.
String fixture(String name) {
  // When running via very_good test --recursive, Directory.current is the
  // package root. Fixtures are in test/fixtures/.
  final testDir = Directory.current;
  return File('${testDir.path}/test/fixtures/$name').readAsStringSync();
}

void main() {
  group('searchModels', () {
    test('asks for GGUF repos sorted by downloads and parses them', () async {
      late Uri requested;
      final client = HuggingFaceClient(
        client: MockClient((request) async {
          requested = request.url;
          return http.Response(fixture('search.json'), 200);
        }),
      );

      final models = await client.searchModels('qwen3');

      expect(requested.host, 'huggingface.co');
      expect(requested.path, '/api/models');
      expect(requested.queryParameters, {
        'search': 'qwen3',
        'filter': 'gguf',
        'sort': 'downloads',
        'direction': '-1',
        'limit': '30',
      });
      expect(models, hasLength(2));
      expect(models.first.id, 'ISTA-DASLab/Qwen3.8-Flash-Next-GSQ-RCO-GGUF');
      expect(models.first.downloads, 7035824);
      expect(models.first.likes, 1254);
      expect(models.first.pipelineTag, 'image-text-to-text');
      expect(models.first.createdAt, DateTime.utc(2026, 9, 7, 9, 41, 37));
    });

    test('tolerates missing counters', () async {
      final client = HuggingFaceClient(
        client: MockClient((_) async => http.Response('[{"id":"a/b"}]', 200)),
      );

      final models = await client.searchModels('x');

      expect(models.single.downloads, 0);
      expect(models.single.likes, 0);
      expect(models.single.pipelineTag, isNull);
    });

    test('a malformed date is an API error, not a FormatException', () async {
      final client = HuggingFaceClient(
        client: MockClient(
          (_) async =>
              http.Response('[{"id":"a/b","createdAt":"not a date"}]', 200),
        ),
      );

      await expectLater(
        client.searchModels('x'),
        throwsA(isA<HuggingFaceApiException>()),
      );
    });

    test('a non-list body is an API error', () async {
      final client = HuggingFaceClient(
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      expect(client.searchModels('x'), throwsA(isA<HuggingFaceApiException>()));
    });
  });

  group('listFiles', () {
    test('lists the tree recursively, with sizes', () async {
      late Uri requested;
      final client = HuggingFaceClient(
        client: MockClient((request) async {
          requested = request.url;
          return http.Response(fixture('tree.json'), 200);
        }),
      );

      final files = await client.listFiles('unsloth/Qwen3.8-27B-GGUF');

      expect(requested.path, '/api/models/unsloth/Qwen3.8-27B-GGUF/tree/main');
      expect(requested.queryParameters, {'recursive': 'true'});
      final shard = files.firstWhere(
        (file) => file.path == 'BF16/Qwen3.8-27B-BF16-00001-of-00002.gguf',
      );
      expect(shard.isFile, isTrue);
      expect(shard.size, 49986159616);
      expect(files.firstWhere((file) => file.path == 'BF16').isFile, isFalse);
    });

    test('follows Link rel="next" across pages', () async {
      final requested = <Uri>[];
      final client = HuggingFaceClient(
        client: MockClient((request) async {
          requested.add(request.url);
          if (request.url.queryParameters['cursor'] == null) {
            return http.Response(
              '[{"type":"file","path":"a-Q4_K_M.gguf","size":1}]',
              200,
              headers: {
                'link':
                    '<https://huggingface.co/api/models/a/b/tree/main'
                    '?recursive=true&cursor=abc>; rel="next"',
              },
            );
          }
          return http.Response(
            '[{"type":"file","path":"a-Q8_0.gguf","size":2}]',
            200,
          );
        }),
      );

      final files = await client.listFiles('a/b');

      expect(files.map((f) => f.path), ['a-Q4_K_M.gguf', 'a-Q8_0.gguf']);
      expect(requested, hasLength(2));
      expect(requested.last.queryParameters['cursor'], 'abc');
    });

    test(
      'a listing longer than maxPages is an error, not a short list',
      () async {
        var calls = 0;
        final client = HuggingFaceClient(
          client: MockClient((request) async {
            calls++;
            return http.Response(
              '[]',
              200,
              headers: {
                'link':
                    '<https://huggingface.co/next?cursor=$calls>; rel="next"',
              },
            );
          }),
        );

        await expectLater(
          client.listFiles('a/b', maxPages: 3),
          throwsA(isA<HuggingFaceApiException>()),
        );
        expect(calls, 3);
      },
    );

    test('exactly maxPages pages with no further link is fine', () async {
      var calls = 0;
      final client = HuggingFaceClient(
        client: MockClient((request) async {
          calls++;
          return http.Response(
            '[]',
            200,
            headers: {
              if (calls < 2)
                'link': '<https://huggingface.co/next?cursor=1>; rel="next"',
            },
          );
        }),
      );

      expect(await client.listFiles('a/b', maxPages: 2), isEmpty);
    });

    test('an error body becomes the exception message', () async {
      final client = HuggingFaceClient(
        client: MockClient(
          (_) async => http.Response('{"error":"Repository not found"}', 404),
        ),
      );

      expect(
        client.listFiles('missing/repo'),
        throwsA(
          isA<HuggingFaceApiException>()
              .having((e) => e.message, 'message', 'Repository not found')
              .having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });
  });

  test('a transport failure is a network exception', () async {
    final client = HuggingFaceClient(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );

    await expectLater(
      client.searchModels('x'),
      throwsA(isA<BackendNetworkException>()),
    );
  });
}
