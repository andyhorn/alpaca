import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:ollama_client/ollama_client.dart' as api;

class ChatSessionMapper {
  domain.ChatSession fromApi(
    String sessionId,
    String model,
    List<api.ChatMessageDto> messages,
  ) {
    return domain.ChatSession(
      id: sessionId,
      model: model,
      title: messages.isEmpty ? 'New chat' : (messages.first.content ?? ''),
      messages: messages.map(fromApiMessage).toList(),
      createdAt: DateTime.now(),
    );
  }

  List<api.ChatMessageDto> toApiMessages(domain.ChatSession session) {
    return session.messages.map(toApiMessage).toList();
  }

  domain.Message fromApiMessage(api.ChatMessageDto message) {
    return domain.Message(
      role: _mapRole(message.role),
      content: message.content ?? '',
    );
  }

  api.ChatMessageDto toApiMessage(domain.Message message) {
    return api.ChatMessageDto(
      role: message.role.value,
      content: message.content,
    );
  }

  domain.Role _mapRole(String role) {
    switch (role) {
      case 'user':
        return domain.Role.user;
      case 'assistant':
        return domain.Role.assistant;
      case 'system':
        return domain.Role.system;
      case 'tool':
        return domain.Role.tool;
      default:
        return domain.Role.user;
    }
  }
}
