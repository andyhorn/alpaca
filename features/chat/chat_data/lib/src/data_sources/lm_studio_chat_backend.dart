import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:uuid/uuid.dart';

import '../mappers/lm_studio_message_mapper.dart';
import '../mappers/lm_studio_model_mapper.dart';
import 'chat_backend.dart';

/// The LM Studio implementation of [ChatBackend].
class LmStudioChatBackend implements ChatBackend {
  LmStudioChatBackend(this._client);

  final LmStudioClient _client;

  static final RegExp _instanceSuffix = RegExp(r':\d+$');

  @override
  Future<List<domain.OllamaModel>> listModels() async {
    final dtos = await _client.listModels();
    final mapper = LmStudioModelMapper();
    return [for (final dto in dtos) mapper.fromApiModel(dto)];
  }

  @override
  Stream<domain.ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<domain.Message> history = const [],
    List<domain.ToolSpec> tools = const [],
    String? systemPrompt,
  }) async* {
    final mapper = LmStudioMessageMapper();
    final messages = [
      if (systemPrompt case final prompt? when prompt.trim().isNotEmpty)
        ChatMessageDto(role: 'system', content: prompt),
      for (final turn in history) mapper.toApiMessage(turn),
      if (message.isNotEmpty) ChatMessageDto(role: 'user', content: message),
    ];

    domain.TokenUsage? usage;
    await for (final event in _client.chat(
      model: modelName,
      messages: messages,
      tools: mapper.toApiTools(tools),
    )) {
      for (final call in event.toolCalls) {
        yield domain.ChatUpdate(
          type: .tool,
          toolCallId: call.id ?? const Uuid().v4(),
          toolName: call.function.name,
          toolArguments: call.function.arguments,
        );
      }
      final content = event.content;
      final thinking = event.reasoning;
      if ((content != null && content.isNotEmpty) ||
          (thinking != null && thinking.isNotEmpty)) {
        yield domain.ChatUpdate(
          type: .response,
          content: content,
          thinking: thinking,
          servedBy: _servedBy(event.model),
        );
      }
      if (event.usage case final reported?
          when reported.promptTokens != null ||
              reported.completionTokens != null) {
        usage = domain.TokenUsage(
          promptTokens: reported.promptTokens,
          completionTokens: reported.completionTokens,
        );
      }
    }
    yield domain.ChatUpdate(type: .complete, done: true, usage: usage);
  }

  @override
  Future<int?> contextLength(String modelName) async {
    final wanted = _withoutInstanceSuffix(modelName);
    final models = await _client.listModels();
    for (final model in models) {
      for (final instance in model.loadedInstances) {
        final id = instance.id;
        if (id != null && _withoutInstanceSuffix(id) == wanted) {
          return instance.config?.contextLength;
        }
      }
    }
    return null;
  }

  /// The model id without the `:n` suffix LM Studio adds to a second
  /// instance, so callers can compare it to the key they asked for.
  String? _servedBy(String? model) =>
      model == null ? null : _withoutInstanceSuffix(model);

  String _withoutInstanceSuffix(String id) =>
      id.replaceFirst(_instanceSuffix, '');
}
