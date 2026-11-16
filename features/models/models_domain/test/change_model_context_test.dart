import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';

class _RecordingRepository implements ModelRepository {
  _RecordingRepository({this.unloadError, this.loadError});

  final Object? unloadError;
  final Object? loadError;
  final List<String> calls = [];

  @override
  ModelCapabilities get capabilities => const ModelCapabilities(
    canPull: false,
    canDelete: false,
    canManageLoad: true,
  );

  @override
  Future<ModelInstance> loadModel(String name, int contextLength) async {
    calls.add('load $name $contextLength');
    if (loadError case final error?) throw error;
    return ModelInstance(id: name, contextLength: contextLength);
  }

  @override
  Future<void> unloadModel(String instanceId) async {
    calls.add('unload $instanceId');
    if (unloadError case final error?) throw error;
  }

  @override
  Future<List<OllamaModel>> listModels() => throw UnimplementedError();

  @override
  Stream<PullProgress> pullModel(String name) => throw UnimplementedError();

  @override
  Stream<PullProgress> pullFromHuggingFace(
    String repoId, {
    String? quantization,
  }) => throw UnimplementedError();

  @override
  Future<void> deleteModel(String name) => throw UnimplementedError();
}

void main() {
  group('ChangeModelContext', () {
    test('unloads the old instance before loading the new one', () async {
      final repository = _RecordingRepository();

      final instance = await ChangeModelContext(repository)(
        name: 'qwen',
        instanceId: 'qwen:2',
        contextLength: 32768,
      );

      expect(repository.calls, ['unload qwen:2', 'load qwen 32768']);
      expect(instance, const ModelInstance(id: 'qwen', contextLength: 32768));
    });

    test('does not load when the unload fails', () async {
      final repository = _RecordingRepository(unloadError: StateError('busy'));

      await expectLater(
        ChangeModelContext(repository)(
          name: 'qwen',
          instanceId: 'qwen',
          contextLength: 4096,
        ),
        throwsStateError,
      );

      expect(repository.calls, ['unload qwen']);
    });

    test('propagates a load failure after the unload', () async {
      final repository = _RecordingRepository(loadError: StateError('oom'));

      await expectLater(
        ChangeModelContext(repository)(
          name: 'qwen',
          instanceId: 'qwen',
          contextLength: 4096,
        ),
        throwsStateError,
      );

      expect(repository.calls, ['unload qwen', 'load qwen 4096']);
    });
  });

  group('LoadModel and UnloadModel', () {
    test('forward to the repository', () async {
      final repository = _RecordingRepository();

      await LoadModel(repository)('qwen', 8192);
      await UnloadModel(repository)('qwen');

      expect(repository.calls, ['load qwen 8192', 'unload qwen']);
    });
  });
}
