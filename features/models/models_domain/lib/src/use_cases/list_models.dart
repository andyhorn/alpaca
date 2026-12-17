import '../models/model.dart';
import '../repositories/model_repository.dart';

class ListModels {
  final ModelRepository repository;

  const ListModels(this.repository);

  Future<List<Model>> call() {
    return repository.listModels();
  }
}
