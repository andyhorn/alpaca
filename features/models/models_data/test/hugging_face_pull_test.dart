import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hugging_face_client/hugging_face_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_data/models_data.dart';
import 'package:models_domain/models_domain.dart';

/// Answers download requests from a queue, in order. A JSON map is a job
/// body; an [Exception] is thrown instead.
class _ScriptedLmStudioClient extends LmStudioClient {
  _ScriptedLmStudioClient(
    List<Object> responses, {
    List<Object> listings = const [],
  }) : _responses = Queue.of(responses),
       _listings = Queue.of(listings),
       super(
         Uri.parse('http://localhost:1234'),
         // Methods this fake does not override must never reach a server.
         client: MockClient((_) async => throw StateError('no network')),
       );

  final Queue<Object> _responses;
  final Queue<Object> _listings;
  int listCount = 0;
  final List<String> calls = [];

  DownloadJobDto _next() {
    final next = _responses.removeFirst();
    if (next is Exception) throw next;
    return DownloadJobDto.tryParse(jsonDecode(jsonEncode(next)))!;
  }

  /// Answers from the queued listings, repeating the last one. A listing is
  /// a list of model keys; an [Exception] is thrown instead.
  @override
  Future<List<LmStudioModelDto>> listModels() async {
    listCount++;
    if (_listings.isEmpty) return const [];
    final next = _listings.length > 1
        ? _listings.removeFirst()
        : _listings.first;
    if (next is Exception) throw next;
    return [
      for (final key in next as List<String>)
        LmStudioModelDto(key: key, type: 'llm'),
    ];
  }

  @override
  Future<DownloadJobDto> downloadModel(
    String model, {
    String? quantization,
  }) async {
    calls.add('download $model ${quantization ?? '-'}');
    return _next();
  }

  @override
  Future<DownloadJobDto> downloadStatus(String jobId) async {
    calls.add('status $jobId');
    return _next();
  }
}

void main() {
  group('LmStudioModelRepository downloads', () {
    // A completed job with no scripted listings never shows a new key, so
    // the wait for it is kept short.
    LmStudioModelRepository repo(_ScriptedLmStudioClient client) =>
        LmStudioModelRepository(
          client,
          pollInterval: Duration.zero,
          listedPollInterval: Duration.zero,
          listedMaxWait: const Duration(milliseconds: 50),
        );

    test('polls the job until it completes, then emits success', () async {
      final client = _ScriptedLmStudioClient([
        {'job_id': 'j', 'status': 'downloading', 'total_size_bytes': 100},
        {
          'job_id': 'j',
          'status': 'downloading',
          'total_size_bytes': 100,
          'downloaded_bytes': 60,
        },
        {'job_id': 'j', 'status': 'completed'},
      ]);

      final events = await repo(client)
          .pullFromHuggingFace('unsloth/Qwen3-4B-GGUF', quantization: 'Q8_0')
          .toList();

      expect(client.calls, [
        'download https://huggingface.co/unsloth/Qwen3-4B-GGUF Q8_0',
        'status j',
        'status j',
      ]);
      expect(events.map((e) => e.status), [
        'downloading',
        'downloading',
        PullProgress.statusFinishing,
        'success',
      ]);
      expect(events.map((e) => e.completed), [null, 60, null, null]);
      expect(events[1].total, 100);
      expect(events[1].digest, 'j');
      expect(events.last.isComplete, isTrue);
    });

    group('waiting for the model to be listed', () {
      test('holds success until a new key is listed', () async {
        final client = _ScriptedLmStudioClient(
          [
            {'job_id': 'j', 'status': 'completed'},
          ],
          listings: [
            ['old'],
            ['old'],
            ['old', 'new'],
          ],
        );
        final listsAtSuccess = <int>[];

        final events = await repo(client).pullModel('x').map((event) {
          listsAtSuccess.add(client.listCount);
          return event;
        }).toList();

        expect(events.map((e) => e.status), [
          PullProgress.statusFinishing,
          'success',
        ]);
        expect(listsAtSuccess.last, 3);
      });

      test('the finishing event shows the download as full', () async {
        final client = _ScriptedLmStudioClient(
          [
            {'job_id': 'j', 'status': 'completed', 'total_size_bytes': 100},
          ],
          listings: [
            <String>[],
            ['new'],
          ],
        );

        final events = await repo(client).pullModel('x').toList();

        final finishing = events.first;
        expect(finishing.isFinishing, isTrue);
        expect(finishing.total, 100);
        expect(finishing.completed, 100);
        expect(finishing.digest, 'j');
      });

      test('emits success when the wait times out', () async {
        final client = _ScriptedLmStudioClient(
          [
            {'job_id': 'j', 'status': 'completed'},
          ],
          listings: [
            ['old'],
          ],
        );

        final events = await LmStudioModelRepository(
          client,
          pollInterval: Duration.zero,
          listedPollInterval: Duration.zero,
          listedMaxWait: const Duration(milliseconds: 20),
        ).pullModel('x').toList();

        expect(client.listCount, greaterThan(2));
        expect(events.last.isComplete, isTrue);
      });

      test('already_downloaded does not list again', () async {
        final client = _ScriptedLmStudioClient([
          {'status': 'already_downloaded'},
        ]);

        final events = await repo(client).pullModel('x').toList();

        expect(client.listCount, 1);
        expect(events.single.isComplete, isTrue);
      });

      test('a listing that cannot be read still ends in success', () async {
        final client = _ScriptedLmStudioClient(
          [
            {'job_id': 'j', 'status': 'completed'},
          ],
          listings: [
            ['old'],
            LmStudioNetworkException('down'),
          ],
        );

        final events = await repo(client).pullModel('x').toList();

        expect(client.listCount, 2);
        expect(events.last.isComplete, isTrue);
      });

      test('cancelling during the wait stops listing', () async {
        final client = _ScriptedLmStudioClient(
          [
            {'job_id': 'j', 'status': 'completed'},
          ],
          listings: [
            ['old'],
          ],
        );

        final subscription = LmStudioModelRepository(
          client,
          pollInterval: Duration.zero,
          listedPollInterval: const Duration(milliseconds: 1),
        ).pullModel('x').listen((_) {});
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await subscription.cancel();
        final lists = client.listCount;
        // More than the pre-download listing: the cancel landed mid-wait.
        expect(lists, greaterThan(1));
        await Future<void>.delayed(const Duration(milliseconds: 30));

        expect(client.listCount, lists);
      });
    });

    test('drops the UD- prefix LM Studio does not use', () async {
      final client = _ScriptedLmStudioClient([
        {'status': 'already_downloaded'},
      ]);

      await repo(client)
          .pullFromHuggingFace(
            'unsloth/gemma-4-12b-it-GGUF',
            quantization: 'UD-Q4_K_XL',
          )
          .toList();

      expect(client.calls, [
        'download https://huggingface.co/unsloth/gemma-4-12b-it-GGUF Q4_K_XL',
      ]);
    });

    test('keeps the started job id when status replies omit it', () async {
      final client = _ScriptedLmStudioClient([
        {'job_id': 'j', 'status': 'downloading'},
        {'status': 'downloading', 'downloaded_bytes': 5},
        {'status': 'completed'},
      ]);

      final events = await repo(client).pullModel('x').toList();

      expect(client.calls, ['download x -', 'status j', 'status j']);
      expect(events.last.isComplete, isTrue);
    });

    test('a catalog id downloads as-is', () async {
      final client = _ScriptedLmStudioClient([
        {'status': 'already_downloaded'},
      ]);

      final events = await repo(client).pullModel('ibm/granite').toList();

      expect(client.calls, ['download ibm/granite -']);
      expect(events.single.isComplete, isTrue);
    });

    test('a failed job is an error with the server reason', () async {
      final client = _ScriptedLmStudioClient([
        {'job_id': 'j', 'status': 'downloading'},
        {'job_id': 'j', 'status': 'failed', 'error': 'disk full'},
      ]);

      await expectLater(
        repo(client).pullModel('x'),
        emitsInOrder([
          isA<PullProgress>(),
          emitsError(
            isA<LmStudioApiException>().having(
              (e) => e.message,
              'message',
              'disk full',
            ),
          ),
        ]),
      );
    });

    test('a paused job keeps polling until it resumes', () async {
      final client = _ScriptedLmStudioClient([
        {'job_id': 'j', 'status': 'downloading'},
        {'job_id': 'j', 'status': 'paused'},
        {'job_id': 'j', 'status': 'downloading'},
        {'job_id': 'j', 'status': 'completed'},
      ]);

      final events = await repo(client).pullModel('x').toList();

      expect(events.map((e) => e.status), [
        'downloading',
        'paused',
        'downloading',
        PullProgress.statusFinishing,
        'success',
      ]);
    });

    test('polls that cannot reach the server are retried', () async {
      final client = _ScriptedLmStudioClient([
        {'job_id': 'j', 'status': 'downloading'},
        LmStudioNetworkException('blip'),
        LmStudioNetworkException('blip'),
        {'job_id': 'j', 'status': 'completed'},
      ]);

      final events = await repo(client).pullModel('x').toList();

      expect(client.calls, [
        'download x -',
        'status j',
        'status j',
        'status j',
      ]);
      // A failed check emits nothing, so speed is not skewed by repeats.
      expect(events.map((e) => e.status), [
        'downloading',
        PullProgress.statusFinishing,
        'success',
      ]);
    });

    test('gives up after maxPollFailures checks in a row fail', () async {
      final client = _ScriptedLmStudioClient([
        {'job_id': 'j', 'status': 'downloading'},
        for (var i = 0; i < 3; i++) LmStudioNetworkException('down'),
      ]);

      await expectLater(
        LmStudioModelRepository(
          client,
          pollInterval: Duration.zero,
          maxPollFailures: 3,
        ).pullModel('x'),
        emitsInOrder([
          isA<PullProgress>(),
          emitsError(isA<LmStudioNetworkException>()),
        ]),
      );
      expect(client.calls.where((c) => c.startsWith('status')), hasLength(3));
    });

    test('an error the server answers with is not retried', () async {
      final client = _ScriptedLmStudioClient([
        {'job_id': 'j', 'status': 'downloading'},
        const LmStudioApiException('job not found', statusCode: 404),
      ]);

      await expectLater(
        repo(client).pullModel('x'),
        emitsInOrder([
          isA<PullProgress>(),
          emitsError(isA<LmStudioApiException>()),
        ]),
      );
      expect(client.calls.where((c) => c.startsWith('status')), hasLength(1));
    });

    test('cancelling stops polling', () async {
      final client = _ScriptedLmStudioClient([
        for (var i = 0; i < 50; i++) {'job_id': 'j', 'status': 'downloading'},
      ]);

      final subscription = repo(client).pullModel('x').listen((_) {});
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();
      final polls = client.calls.length;
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(client.calls.length, polls);
      expect(polls, lessThan(50));
    });
  });

  group('HuggingFaceCatalogRepository', () {
    test('groups a real repo tree into quantizations', () async {
      final repository = HuggingFaceCatalogRepository(
        HuggingFaceClient(
          client: MockClient(
            (_) async => http.Response(
              File('test/fixtures/hf_tree.json').readAsStringSync(),
              200,
            ),
          ),
        ),
      );

      final quants = await repository.quantizations('unsloth/Qwen3.8-27B-GGUF');
      final labels = quants.map((q) => q.label).toList();

      expect(labels, contains('UD-Q4_K_M'));
      expect(labels, contains('Q8_0'));
      // Shards sum into one entry.
      final bf16 = quants.singleWhere((q) => q.label == 'BF16');
      expect(bf16.fileCount, 2);
      expect(bf16.sizeBytes, 49986159616 + 4671576000);
      // Projector, draft model and imatrix are not offered; Q4_0 comes only
      // from the main file, not the mtp- draft.
      expect(
        quants.singleWhere((q) => q.label == 'Q4_0').sizeBytes,
        16056478688,
      );
      expect(labels, isNot(contains('F16')));
      // Smallest first.
      expect(quants.first.label, 'UD-IQ1_S');
      expect(quants.length, 26);
    });
  });

  group('CatalogMapper.quantizationsFromFiles', () {
    HfFileDto file(String path, int size) =>
        HfFileDto(type: 'file', path: path, size: size);

    test('names shards from their folder and sums them', () {
      final quants = CatalogMapper.quantizationsFromFiles([
        file('Q8_0/model-00001-of-00002.gguf', 10),
        file('Q8_0/model-00002-of-00002.gguf', 5),
      ]);

      expect(quants, [
        const CatalogQuantization(label: 'Q8_0', sizeBytes: 15, fileCount: 2),
      ]);
    });

    test('flags a quantization that a draft model shares', () {
      final quants = CatalogMapper.quantizationsFromFiles([
        file('model-Q8_0.gguf', 100),
        file('MTP/mtp-model-Q8_0.gguf', 5),
        file('model-Q4_K_M.gguf', 60),
        file('mtp-model.gguf', 5),
      ]);

      expect(quants, [
        const CatalogQuantization(label: 'Q4_K_M', sizeBytes: 60),
        const CatalogQuantization(
          label: 'Q8_0',
          sizeBytes: 100,
          hasDraftFile: true,
        ),
      ]);
    });

    test('flags a quantization whose draft model sits in a label folder', () {
      final quants = CatalogMapper.quantizationsFromFiles([
        file('model-Q8_0.gguf', 100),
        file('Q8_0/mtp-model.gguf', 5),
      ]);

      expect(quants.single.hasDraftFile, isTrue);
    });

    test('groups names that differ only in case', () {
      final quants = CatalogMapper.quantizationsFromFiles([
        file('foo-Q4_K_M.gguf', 7),
        file('bar-q4_k_m.gguf', 7),
      ]);

      expect(quants.single.label, 'Q4_K_M');
    });
  });

  group('CatalogMapper.draftQuantizationLabel', () {
    for (final (path, label) in [
      ('MTP/mtp-gemma-4-12b-it-Q8_0.gguf', 'Q8_0'),
      ('mtp-Model-UD-Q4_K_XL.gguf', 'UD-Q4_K_XL'),
      ('mtp-gemma-4-12b-it.gguf', null),
      ('mtp-model-imatrix-Q8_0.gguf', null),
      ('gemma-4-12b-it-Q8_0.gguf', null),
      ('mmproj-F16.gguf', null),
    ]) {
      test('$path -> $label', () {
        expect(CatalogMapper.draftQuantizationLabel(path), label);
      });
    }
  });

  group('CatalogMapper.quantizationLabel', () {
    for (final (path, label) in [
      ('Qwen3-4B-Q4_K_M.gguf', 'Q4_K_M'),
      ('Llama-3.2-1B-Instruct-IQ3_M.gguf', 'IQ3_M'),
      ('model.Q5_0.gguf', 'Q5_0'),
      ('Model-UD-Q4_K_XL.gguf', 'UD-Q4_K_XL'),
      ('BF16/Model-BF16-00001-of-00002.gguf', 'BF16'),
      ('gpt-oss-20b-MXFP4.gguf', 'MXFP4'),
      ('model-q8_0.gguf', 'Q8_0'),
      ('Q8_0/model-00001-of-00002.gguf', 'Q8_0'),
      ('ud-q4_k_xl/model.gguf', 'UD-Q4_K_XL'),
      ('model.gguf', null),
      ('weights/model.gguf', null),
      ('mmproj-F16.gguf', null),
      ('mtp-model-Q8_0.gguf', null),
      ('model-imatrix-Q8_0.gguf', null),
      ('README.md', null),
    ]) {
      test('$path -> $label', () {
        expect(CatalogMapper.quantizationLabel(path), label);
      });
    }
  });
}
