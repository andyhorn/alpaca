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

  /// The stream [pullModel] returns; when null, pulls complete immediately
  /// with a success event.
  Stream<PullProgress> Function(String name)? pullStream;

  final List<String> pulledModels = [];
  final List<String> deletedModels = [];
  int listCallCount = 0;

  @override
  Future<List<OllamaModel>> listModels() async {
    listCallCount++;
    if (listError case final error?) throw error;
    return models;
  }

  @override
  Stream<PullProgress> pullModel(String name) {
    pulledModels.add(name);
    return pullStream?.call(name) ??
        Stream.value(const PullProgress(status: 'success'));
  }

  @override
  Future<void> deleteModel(String name) async {
    if (deleteError case final error?) throw error;
    deletedModels.add(name);
  }
}
