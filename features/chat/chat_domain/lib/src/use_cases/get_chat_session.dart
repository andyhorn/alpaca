import '../models/chat_session.dart';
import '../repositories/chat_repository.dart';

class GetChatSession {
  final ChatRepository repository;

  const GetChatSession(this.repository);

  Future<ChatSession?> call(String sessionId) {
    return repository.getChatSession(sessionId);
  }
}
