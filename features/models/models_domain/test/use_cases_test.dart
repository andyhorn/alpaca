import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';

class _FakeModelRepository implements ModelRepository {
  final List<OllamaModel> modelsToReturn = [];
  final List<PullProgress> progressToYield = [];

  String? deletedModelName;
  String? pulledModelName;

  @override
  ModelCapabilities get capabilities => const ModelCapabilities(
    canPull: true,
    canDelete: true,
    canManageLoad: false,
  );

  @override
  Future<List<OllamaModel>> listModels() async => modelsToReturn;

  @override
  Stream<PullProgress> pullModel(String name) async* {
    pulledModelName = name;
    for (final progress in progressToYield) {
      yield progress;
    }
  }

  ({String repoId, String? quantization})? catalogPull;

  @override
  Stream<PullProgress> pullFromHuggingFace(
    String repoId, {
    String? quantization,
  }) async* {
    catalogPull = (repoId: repoId, quantization: quantization);
    for (final progress in progressToYield) {
      yield progress;
    }
  }

  @override
  Future<void> deleteModel(String name) async {
    deletedModelName = name;
  }

  @override
  Future<ModelInstance> loadModel(String name, int contextLength) {
    throw UnimplementedError();
  }

  @override
  Future<void> unloadModel(String instanceId) {
    throw UnimplementedError();
  }
}

void main() {
  late _FakeModelRepository repository;

  setUp(() {
    repository = _FakeModelRepository();
  });

  group('ListModels', () {
    test('returns models from repository', () async {
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.now(),
        size: 100,
        digest: 'd',
      );
      repository.modelsToReturn.add(model);
      final useCase = ListModels(repository);

      final result = await useCase();

      expect(result, equals([model]));
    });

    test('returns empty list when server has no models', () async {
      final useCase = ListModels(repository);

      final result = await useCase();

      expect(result, isEmpty);
    });
  });

  group('PullCatalogModel', () {
    test('passes the repo and quantization to the repository', () async {
      final repository = _FakeModelRepository()
        ..progressToYield.add(const PullProgress(status: 'success'));

      final events = await PullCatalogModel(
        repository,
      )('unsloth/Qwen3-4B-GGUF', quantization: 'Q4_K_M').toList();

      expect(repository.catalogPull, (
        repoId: 'unsloth/Qwen3-4B-GGUF',
        quantization: 'Q4_K_M',
      ));
      expect(events.single.isComplete, isTrue);
    });
  });

  group('PullModel', () {
    test('forwards model name to repository and yields progress', () async {
      repository.progressToYield.add(
        const PullProgress(status: 'downloading', total: 100, completed: 50),
      );
      repository.progressToYield.add(const PullProgress(status: 'success'));
      final useCase = PullModel(repository);

      final progress = await useCase('llama3').toList();

      expect(progress, hasLength(2));
      expect(progress.first.fractionComplete, equals(0.5));
      expect(progress.last.isComplete, isTrue);
      expect(repository.pulledModelName, equals('llama3'));
    });

    test('yields no events when the repository emits none', () async {
      final useCase = PullModel(repository);

      final progress = await useCase('llama3').toList();

      expect(progress, isEmpty);
      expect(repository.pulledModelName, equals('llama3'));
    });
  });

  group('DeleteModel', () {
    test('forwards model name to repository', () async {
      final useCase = DeleteModel(repository);

      await useCase('llama3');

      expect(repository.deletedModelName, equals('llama3'));
    });
  });
}
