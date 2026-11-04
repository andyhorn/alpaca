import '../repositories/chat_repository.dart';

class SelectModel {
  final ChatRepository repository;

  const SelectModel(this.repository);

  Future<void> call(String modelName) {
    return repository.selectModel(modelName);
  }
}
