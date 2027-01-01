import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_data/models_data.dart';
import 'package:models_domain/models_domain.dart';

const _fixtures = '../../../shared/lm_studio_client/test/fixtures';

Map<String, dynamic> _fixture(String name) {
  final text = File('$_fixtures/$name').readAsStringSync();
  return jsonDecode(text) as Map<String, dynamic>;
}

List<LmStudioModelDto> _models(Map<String, dynamic> listing) {
  final models = listing['models'] as List<dynamic>;
  return [
    for (final model in models)
      LmStudioModelDto.fromJson(model as Map<String, dynamic>),
  ];
}

class _FakeLmStudioClient extends LmStudioClient {
  _FakeLmStudioClient({required this.listing, this.deleteError})
    : super(Uri.parse('http://localhost:1234'));

  List<LmStudioModelDto> listing;
  final Object? deleteError;
  final List<String> calls = [];

  @override
  Future<List<LmStudioModelDto>> listModels() async {
    calls.add('list');
    return listing;
  }

  @override
  Future<void> deleteModel(String model) async {
    calls.add('delete $model');
    if (deleteError case final error?) throw error;
  }
}

void main() {
  group('LmStudioModelRepository.deleteModel', () {
    test('deletes an unloaded model', () async {
      final client = _FakeLmStudioClient(
        listing: _models(_fixture('native_models.json')),
      );

      await LmStudioModelRepository(client).deleteModel('prism-ml/bonsai-27b');

      expect(client.calls, ['list', 'delete prism-ml/bonsai-27b']);
    });

    test('blocks a loaded model and leaves it intact', () async {
      final client = _FakeLmStudioClient(
        listing: _models(_fixture('native_models.json')),
      );

      await expectLater(
        LmStudioModelRepository(client).deleteModel('qwen/qwen3.5-9b'),
        throwsA(
          isA<ModelInUseException>().having(
            (e) => e.message,
            'message',
            'qwen/qwen3.5-9b is loaded. Unload it before deleting it.',
          ),
        ),
      );

      expect(client.calls, ['list']); // no delete call reached the server
    });

    test('is a no-op for a model that is not listed', () async {
      final client = _FakeLmStudioClient(listing: const []);

      await LmStudioModelRepository(client).deleteModel('gone');

      expect(client.calls, ['list']);
    });

    test('propagates a server failure', () async {
      final error = LmStudioApiException('model is loaded', statusCode: 400);
      final client = _FakeLmStudioClient(
        listing: _models(_fixture('native_models.json')),
        deleteError: error,
      );

      await expectLater(
        LmStudioModelRepository(client).deleteModel('prism-ml/bonsai-27b'),
        throwsA(same(error)),
      );
    });
  });
}
