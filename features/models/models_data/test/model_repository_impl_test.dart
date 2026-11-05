import 'package:flutter_test/flutter_test.dart';
import 'package:models_data/models_data.dart';


import 'package:ollama_client/ollama_client.dart';


/// A fake OllamaClient for unit testing.
class FakeOllamaClient extends OllamaClient {
  FakeOllamaClient() : super(Uri.parse('http://localhost:11434'));

  @override
  Future<List<OllamaModelDto>> listModels() async {
    return [
      OllamaModelDto(
        name: 'test-model',
        model: 'test-model',
        modifiedAt: DateTime.utc(2025, 1, 1),
        size: 12345,
        digest: 'abc123',
        details: ModelDetailsDto(
          parentModel: null,
          format: null,
          family: 'test-family',
          families: ['test-family'],
          parameterSize: '7B',
          quantizationLevel: 'Q4',
        ),
      ),
    ];
  }

  @override
  Future<void> deleteModel(String model) async {
    // No-op for fake.
  }

  @override
  Stream<PullProgressDto> pullModel(String model) async* {
    // Emit a few progress events.
    yield PullProgressDto(status: 'pulling manifest');
    yield PullProgressDto(status: 'downloading', total: 100, completed: 40);
    yield PullProgressDto(status: 'success');
  }
}

void main() {
  group('ModelRepositoryImpl', () {
    final client = FakeOllamaClient();
    final repo = ModelRepositoryImpl(client);

    test('listModels maps DTOs to domain models', () async {
      final models = await repo.listModels();
      expect(models, hasLength(1));
      final model = models.first;
      expect(model.name, 'test-model');
      expect(model.details?.family, 'test-family');
    });

    test('pullModel streams mapped PullProgress', () async {
      final stream = repo.pullModel('test-model');
      final events = await stream.toList();
      expect(events, hasLength(3));
      expect(events[0].status, 'pulling manifest');
      expect(events[1].status, 'downloading');
      expect(events[1].total, 100);
      expect(events[1].completed, 40);
      expect(events[2].isComplete, true);
    });

    test('error from client propagates', () async {
      // Create a client that throws on listModels.
      final badClient = _BadClient();
      final badRepo = ModelRepositoryImpl(badClient);
      expect(() => badRepo.listModels(), throwsA(isA<OllamaApiException>()));
    });
  });
}

/// Helper client that throws an API exception for listModels.
class _BadClient extends OllamaClient {
  _BadClient() : super(Uri.parse('http://localhost:11434'));

  @override
  Future<List<OllamaModelDto>> listModels() async {
    throw OllamaApiException('test error');
  }

  @override
  Future<void> deleteModel(String model) async {}

  @override
  Stream<PullProgressDto> pullModel(String model) async* {}
}
