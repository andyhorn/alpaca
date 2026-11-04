import '../repositories/chat_repository.dart';

class SendMessageRequest {
  final String sessionId;
  final String message;
  final String modelName;

  const SendMessageRequest({
    required this.sessionId,
    required this.message,
    required this.modelName,
  });
}

class SendMessage {
  final ChatRepository repository;

  const SendMessage(this.repository);

  Stream<ChatUpdate> call(SendMessageRequest request) {
    return repository.sendMessage(
      message: request.message,
      modelName: request.modelName,
    );
  }
}
