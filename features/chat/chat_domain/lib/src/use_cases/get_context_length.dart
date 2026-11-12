import '../repositories/chat_repository.dart';

/// Reads the context window, in tokens, the server has loaded for a model;
/// null when the model is unknown or not loaded.
class GetContextLength {
  final ChatRepository repository;

  const GetContextLength(this.repository);

  Future<int?> call(String modelName) {
    return repository.contextLength(modelName);
  }
}
