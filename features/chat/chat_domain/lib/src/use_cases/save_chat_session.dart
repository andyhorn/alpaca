import '../repositories/chat_repository.dart';
import '../models/chat_session.dart';

class SaveChatSession {
  final ChatRepository repository;

  const SaveChatSession(this.repository);

  Future<void> call(ChatSession session) {
    return repository.saveChatSession(session);
  }
}
