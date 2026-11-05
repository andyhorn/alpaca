import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:ollama_client/ollama_client.dart' as api;

class MessageMapper {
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
