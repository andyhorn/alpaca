import '../repositories/model_repository.dart';

class DeleteModel {
  final ModelRepository repository;

  const DeleteModel(this.repository);

  Future<void> call(String name) {
    return repository.deleteModel(name);
  }
}
