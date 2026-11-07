import '../repositories/model_repository.dart';

/// Unloads one loaded model instance.
class UnloadModel {
  final ModelRepository repository;

  const UnloadModel(this.repository);

  Future<void> call(String instanceId) {
    return repository.unloadModel(instanceId);
  }
}
