import '../repositories/chat_repository.dart';

import '../models/message.dart';

class SendMessageRequest {
  final String sessionId;
  final String message;
  final String modelName;
  final List<Message> history;

  const SendMessageRequest({
    required this.sessionId,
    required this.message,
    required this.modelName,
    this.history = const [],
  });
}

class SendMessage {
  final ChatRepository repository;

  const SendMessage(this.repository);

  Stream<ChatUpdate> call(SendMessageRequest request) {
    return repository.sendMessage(
      message: request.message,
      modelName: request.modelName,
      history: request.history,
    );
  }
}
