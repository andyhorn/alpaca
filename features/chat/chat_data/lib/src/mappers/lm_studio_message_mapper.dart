import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:lm_studio_client/lm_studio_client.dart' as api;

/// Maps domain conversation turns and tool specs to LM Studio's
/// OpenAI-compatible request shapes.
class LmStudioMessageMapper {
  /// Tool-call arguments stay JSON strings, the only form the server
  /// accepted. An assistant tool turn keeps a string `content`, because
  /// whether the server accepts `null` there is unverified.
  api.ChatMessageDto toApiMessage(domain.Message turn) {
    if (turn.role == domain.Role.tool) {
      return api.ChatMessageDto(
        role: turn.role.value,
        content: turn.content,
        toolCallId: turn.toolResults?.firstOrNull?.toolCallId,
      );
    }
    final calls = turn.toolCalls;
    if (turn.role == domain.Role.assistant &&
        calls != null &&
        calls.isNotEmpty) {
      return api.ChatMessageDto(
        role: turn.role.value,
        content: turn.content,
        toolCalls: [
          for (final call in calls)
            api.ToolCallDto(
              id: call.id,
              function: api.ToolCallFunctionDto(
                name: call.name,
                arguments: call.arguments,
              ),
            ),
        ],
      );
    }
    return api.ChatMessageDto(role: turn.role.value, content: turn.content);
  }

  /// The tools to advertise, or `null` for a plain chat call.
  List<api.ToolDto>? toApiTools(List<domain.ToolSpec> specs) {
    if (specs.isEmpty) return null;
    return [
      for (final spec in specs)
        api.ToolDto(
          function: api.ToolFunctionDto(
            name: spec.name,
            description: spec.description,
            parameters: spec.parameters.isEmpty ? null : spec.parameters,
          ),
        ),
    ];
  }
}
