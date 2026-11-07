import '../models/model.dart';
import '../repositories/model_repository.dart';

/// Reloads a loaded model at a different context length.
class ChangeModelContext {
  final ModelRepository repository;

  const ChangeModelContext(this.repository);

  /// Replaces the loaded [instanceId] of [name] with a new instance loaded at
  /// [contextLength].
  ///
  /// The old instance is unloaded first, because loading again would create a
  /// second instance. If the unload fails, nothing is loaded and the error
  /// propagates. If the load fails, the model stays unloaded.
  Future<ModelInstance> call({
    required String name,
    required String instanceId,
    required int contextLength,
  }) async {
    await repository.unloadModel(instanceId);
    return repository.loadModel(name, contextLength);
  }
}
