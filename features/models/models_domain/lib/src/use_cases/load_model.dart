import '../models/model.dart';
import '../repositories/model_repository.dart';

/// Loads a model with a chosen context length.
class LoadModel {
  final ModelRepository repository;

  const LoadModel(this.repository);

  Future<ModelInstance> call(String name, int contextLength) {
    return repository.loadModel(name, contextLength);
  }
}
