import '../repositories/model_repository.dart';

/// Deletes a downloaded model from the server.
class DeleteModel {
  final ModelRepository repository;

  const DeleteModel(this.repository);

  Future<void> call(String name) {
    return repository.deleteModel(name);
  }
}
