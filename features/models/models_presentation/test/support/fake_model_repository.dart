import 'package:models_domain/models_domain.dart';

/// Builds a [Model] with details for tests.
Model testModel(
  String name, {
  String? family = 'llama',
  String? parameterSize = '8B',
  String? quantizationLevel = 'Q4_K_M',
  int size = 4 * 1024 * 1024 * 1024,
}) {
  return Model(
    name: name,
    model: name,
    modifiedAt: DateTime.utc(2026, 1, 1),
    size: size,
    digest: 'digest-$name',
    details: ModelDetails(
      family: family,
      parameterSize: parameterSize,
      quantizationLevel: quantizationLevel,
    ),
  );
}

/// A configurable in-memory [ModelRepository] for bloc and widget tests.
class FakeModelRepository implements ModelRepository {
  FakeModelRepository({
    this.models = const [],
    this.listError,
    this.pullStream,
    this.loadError,
    this.unloadError,
    this.deleteError,
    this.loadGate,
    this.deleteGate,
  });

  List<Model> models;
  Object? listError;
  Object? loadError;
  Object? unloadError;
  Object? deleteError;

  /// When set, [loadModel] waits for it before finishing, so tests can
  /// observe the busy state mid-action.
  Future<void>? loadGate;

  /// When set, [deleteModel] waits for it before finishing, so tests can
  /// observe the busy state mid-action.
  Future<void>? deleteGate;

  /// The stream [pullModel] returns; when null, pulls complete immediately
  /// with a success event.
  Stream<PullProgress> Function(String name)? pullStream;

  final List<String> pulledModels = [];
  final List<({String name, int contextLength})> loadedModels = [];
  final List<String> unloadedInstances = [];
  final List<String> deletedModels = [];
  final List<String> calls = [];
  int listCallCount = 0;

  @override
  Future<List<Model>> listModels() async {
    listCallCount++;
    calls.add('list');
    if (listError case final error?) throw error;
    return models;
  }

  @override
  Stream<PullProgress> pullModel(String name) {
    pulledModels.add(name);
    return pullStream?.call(name) ??
        Stream.value(const PullProgress(status: 'success'));
  }

  final List<({String repoId, String? quantization})> catalogPulls = [];

  @override
  Stream<PullProgress> pullFromHuggingFace(
    String repoId, {
    String? quantization,
  }) {
    catalogPulls.add((repoId: repoId, quantization: quantization));
    final name = quantization == null ? repoId : '$repoId:$quantization';
    return pullStream?.call(name) ??
        Stream.value(const PullProgress(status: 'success'));
  }

  @override
  Future<ModelInstance> loadModel(String name, int contextLength) async {
    calls.add('load');
    if (loadGate case final gate?) await gate;
    if (loadError case final error?) throw error;
    loadedModels.add((name: name, contextLength: contextLength));
    return ModelInstance(id: name, contextLength: contextLength);
  }

  @override
  Future<void> unloadModel(String instanceId) async {
    calls.add('unload');
    if (unloadError case final error?) throw error;
    unloadedInstances.add(instanceId);
  }

  @override
  Future<void> deleteModel(String name) async {
    calls.add('delete');
    if (deleteGate case final gate?) await gate;
    if (deleteError case final error?) throw error;
    deletedModels.add(name);
    models = [for (final model in models) if (model.name != name) model];
  }
}
