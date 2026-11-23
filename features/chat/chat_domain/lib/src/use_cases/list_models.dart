import '../repositories/chat_repository.dart';
import '../models/model.dart';

class ListModels {
  final ChatRepository repository;

  const ListModels(this.repository);

  Future<List<Model>> call() {
    return repository.listModels();
  }
}
