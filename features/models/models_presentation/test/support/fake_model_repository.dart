import 'package:models_domain/models_domain.dart';

/// Builds an [OllamaModel] with details for tests.
OllamaModel testModel(
  String name, {
  String? family = 'llama',
  String? parameterSize = '8B',
  String? quantizationLevel = 'Q4_K_M',
  int size = 4 * 1024 * 1024 * 1024,
}) {
  return OllamaModel(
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
    this.deleteError,
    this.pullStream,
    this.loadError,
    this.unloadError,
    this.loadGate,
    this.capabilities = const ModelCapabilities(
      canPull: true,
      canDelete: true,
      canManageLoad: false,
    ),
  });

  @override
  final ModelCapabilities capabilities;

  List<OllamaModel> models;
  Object? listError;
  Object? deleteError;
  Object? loadError;
  Object? unloadError;

  /// When set, [loadModel] waits for it before finishing, so tests can
  /// observe the busy state mid-action.
  Future<void>? loadGate;

  /// The stream [pullModel] returns; when null, pulls complete immediately
  /// with a success event.
  Stream<PullProgress> Function(String name)? pullStream;

  final List<String> pulledModels = [];
  final List<String> deletedModels = [];
  final List<({String name, int contextLength})> loadedModels = [];
  final List<String> unloadedInstances = [];
  final List<String> calls = [];
  int listCallCount = 0;

  @override
  Future<List<OllamaModel>> listModels() async {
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
  Future<void> deleteModel(String name) async {
    if (deleteError case final error?) throw error;
    deletedModels.add(name);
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
}
