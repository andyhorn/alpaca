import '../repositories/chat_repository.dart';

class DeleteChatSession {
  final ChatRepository repository;

  const DeleteChatSession(this.repository);

  Future<void> call(String sessionId) {
    return repository.deleteChatSession(sessionId);
  }
}
