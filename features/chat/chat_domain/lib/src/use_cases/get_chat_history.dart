import '../repositories/chat_repository.dart';
import '../models/chat_session.dart';

class GetChatHistory {
  final ChatRepository repository;

  const GetChatHistory(this.repository);

  Future<List<ChatSession>> call() {
    return repository.getChatHistory();
  }
}
