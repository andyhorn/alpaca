import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lm_studio_client/lm_studio_client.dart';

void main() {
  final baseUrl = Uri.parse('http://localhost:1234');

  group('downloadModel', () {
    test('posts the model and quantization and returns the job', () async {
      late http.Request sent;
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((request) async {
          sent = request;
          return http.Response(
            '{"job_id":"job_1","status":"downloading",'
            '"total_size_bytes":100,"downloaded_bytes":0}',
            200,
          );
        }),
      );

      final job = await client.downloadModel(
        'https://huggingface.co/unsloth/Qwen3-4B-GGUF',
        quantization: 'Q4_K_M',
      );

      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/v1/models/download');
      expect(jsonDecode(sent.body), {
        'model': 'https://huggingface.co/unsloth/Qwen3-4B-GGUF',
        'quantization': 'Q4_K_M',
      });
      expect(job.jobId, 'job_1');
      expect(job.status, 'downloading');
      expect(job.totalBytes, 100);
      expect(job.downloadedBytes, 0);
      expect(job.isCompleted, isFalse);
    });

    test('a catalog id is sent without a quantization', () async {
      late http.Request sent;
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((request) async {
          sent = request;
          return http.Response('{"status":"already_downloaded"}', 200);
        }),
      );

      final job = await client.downloadModel('ibm/granite-4-micro');

      expect(jsonDecode(sent.body), {'model': 'ibm/granite-4-micro'});
      expect(job.jobId, isNull);
      expect(job.isCompleted, isTrue);
    });

    test('a 404 says the server is too old to download', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => http.Response('Not Found', 404)),
      );

      await expectLater(
        client.downloadModel('x'),
        throwsA(
          isA<LmStudioApiException>().having(
            (e) => e.message,
            'message',
            contains('0.4 or later'),
          ),
        ),
      );
    });

    test('a 404 with an error body shows the server message', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response(
            '{"error":{"type":"model_not_found","message":"Requested '
            "quantization 'UD-Q4_K_XL' not found. Available quantizations "
            'are: Q4_K_XL"}}',
            404,
          ),
        ),
      );

      await expectLater(
        client.downloadModel('x', quantization: 'UD-Q4_K_XL'),
        throwsA(
          isA<LmStudioApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having(
                (e) => e.message,
                'message',
                contains("quantization 'UD-Q4_K_XL' not found"),
              ),
        ),
      );
    });

    test('an error body on a 200 is an API exception', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient(
          (_) async => http.Response('{"error":"Model not found"}', 200),
        ),
      );

      await expectLater(
        client.downloadModel('nope/nope'),
        throwsA(
          isA<LmStudioApiException>().having(
            (e) => e.message,
            'message',
            'Model not found',
          ),
        ),
      );
    });

    test('a body with no status is an unexpected shape', () async {
      final client = LmStudioClient(
        baseUrl,
        client: MockClient((_) async => http.Response('{"ok":true}', 200)),
      );

      await expectLater(
        client.downloadModel('x'),
        throwsA(isA<LmStudioApiException>()),
      );
    });
  });

  test('downloadStatus reads the job by id', () async {
    late http.Request sent;
    final client = LmStudioClient(
      baseUrl,
      client: MockClient((request) async {
        sent = request;
        return http.Response(
          '{"job_id":"job_1","status":"failed","error":"disk full"}',
          200,
        );
      }),
    );

    final job = await client.downloadStatus('job_1');

    expect(sent.method, 'GET');
    expect(sent.url.path, '/api/v1/models/download/status/job_1');
    expect(job.isFailed, isTrue);
    expect(job.error, 'disk full');
  });

  test('a failed job with an invalid_api_key error is still a job', () async {
    final client = LmStudioClient(
      baseUrl,
      tokenProvider: () async => 'abc',
      client: MockClient(
        (_) async => http.Response(
          '{"job_id":"job_1","status":"failed","error":'
          '{"code":"invalid_api_key","message":"Hugging Face refused"}}',
          200,
        ),
      ),
    );

    final job = await client.downloadStatus('job_1');

    expect(job.isFailed, isTrue);
    expect(job.error, DownloadJobDto.keyRejectedError);
  });

  test(
    'a started job with an invalid_api_key error keeps no server text',
    () async {
      final client = LmStudioClient(
        baseUrl,
        tokenProvider: () async => 'abc',
        client: MockClient(
          (_) async => http.Response(
            '{"job_id":"job_1","status":"failed","error":{"code":'
            '"invalid_api_key","message":"Malformed token: abc******."}}',
            200,
          ),
        ),
      );

      final job = await client.downloadModel('x');

      expect(job.isFailed, isTrue);
      expect(job.error, DownloadJobDto.keyRejectedError);
    },
  );

  test('a 404 on a status check reports the job, not the version', () async {
    final client = LmStudioClient(
      baseUrl,
      client: MockClient(
        (_) async => http.Response('{"error":"job not found"}', 404),
      ),
    );

    await expectLater(
      client.downloadStatus('gone'),
      throwsA(
        isA<LmStudioApiException>()
            .having((e) => e.message, 'message', 'job not found')
            .having((e) => e.statusCode, 'statusCode', 404),
      ),
    );
  });

  test(
    'starting a download waits for longTimeout, not requestTimeout',
    () async {
      final client = LmStudioClient(
        baseUrl,
        requestTimeout: const Duration(milliseconds: 10),
        longTimeout: const Duration(seconds: 5),
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return http.Response('{"job_id":"j","status":"downloading"}', 200);
        }),
      );

      final job = await client.downloadModel('x');

      expect(job.jobId, 'j');
    },
  );

  group('DownloadJobDto.tryParse', () {
    test('accepts alternative counter names and nested errors', () {
      final job = DownloadJobDto.tryParse({
        'status': 'failed',
        'total_bytes': 10,
        'completed_bytes': 4,
        'error': {'message': 'boom'},
      })!;

      expect(job.totalBytes, 10);
      expect(job.downloadedBytes, 4);
      expect(job.error, 'boom');
    });

    test('returns null without a status', () {
      expect(DownloadJobDto.tryParse({'job_id': 'x'}), isNull);
      expect(DownloadJobDto.tryParse([]), isNull);
    });
  });
}
