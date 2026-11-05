import '../repositories/chat_repository.dart';

/// Reads the model name last selected by the user, if any.
class GetSelectedModel {
  final ChatRepository repository;

  const GetSelectedModel(this.repository);

  Future<String?> call() {
    return repository.getSelectedModel();
  }
}
