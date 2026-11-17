import 'dart:async';
import 'dart:convert';

import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:ollama_client/ollama_client.dart';
import 'package:uuid/uuid.dart';

import '../mappers/model_mapper.dart';
import 'chat_backend.dart';
import 'forwarded_stream.dart';

/// Wire tool-call arguments arrive as a JSON-encoded string or a decoded
/// object depending on endpoint and version; the domain keeps the string form.
String _argumentsForDomain(Object? arguments) {
  if (arguments is String) return arguments;
  try {
    return jsonEncode(arguments);
  } on JsonUnsupportedObjectError {
    return '$arguments';
  }
}

/// Outgoing assistant tool_calls use the decoded object form Ollama accepts.
Object? _argumentsForWire(String arguments) {
  try {
    return jsonDecode(arguments);
  } on FormatException {
    return arguments;
  }
}

/// Maps a domain message to the Ollama chat DTO, keeping tool payloads.
ChatMessageDto _messageDto(domain.Message turn) {
  if (turn.role == .tool) {
    return ChatMessageDto(role: turn.role.value, content: turn.content);
  }
  final calls = turn.toolCalls;
  if (turn.role == .assistant && calls != null && calls.isNotEmpty) {
    return ChatMessageDto(
      role: turn.role.value,
      content: turn.content.isEmpty ? null : turn.content,
      toolCalls: [
        for (final call in calls)
          ToolCallDto(
            id: call.id,
            type: 'function',
            function: FunctionCallDto(
              name: call.name,
              arguments: _argumentsForWire(call.arguments),
            ),
          ),
      ],
    );
  }
  return ChatMessageDto(role: turn.role.value, content: turn.content);
}

/// Advertises the requested tools to Ollama, or `null` for a plain chat call.
List<ToolDto>? _toolDtos(List<domain.ToolSpec>? specs) {
  if (specs == null || specs.isEmpty) return null;
  return [
    for (final spec in specs)
      ToolDto(
        function: ToolFunctionDto(
          name: spec.name,
          description: spec.description,
          parameters: spec.parameters.isEmpty ? null : spec.parameters,
        ),
      ),
  ];
}

/// The Ollama implementation of [ChatBackend].
class OllamaChatBackend implements ChatBackend {
  OllamaChatBackend(this._client);

  final OllamaClient _client;

  @override
  Future<List<domain.OllamaModel>> listModels() async {
    final dtos = await _client.listModels();
    return dtos.map((dto) => ModelMapper().fromApiModel(dto)).toList();
  }

  @override
  Stream<domain.ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<domain.Message> history = const [],
    List<domain.ToolSpec> tools = const [],
    String? systemPrompt,
  }) {
    // Replay the earlier turns so the model keeps the conversation context;
    // tool-call and tool-result turns keep their payloads so Ollama can match
    // results to the calls it issued.
    final messages = [
      if (systemPrompt case final prompt? when prompt.trim().isNotEmpty)
        ChatMessageDto(role: 'system', content: prompt),
      for (final turn in history) _messageDto(turn),
      // An empty message continues a turn whose tool results are already in
      // the replayed history, so no extra user turn is appended.
      if (message.isNotEmpty) ChatMessageDto(role: 'user', content: message),
    ];
    // Stream chat response from Ollama.
    return forwardedStream<ChatChunkDto, domain.ChatUpdate>(
      source: () => _client.chat(
        model: modelName,
        messages: messages,
        tools: _toolDtos(tools),
      ),
      onEvent: _onChunk,
    );
  }

  bool _onChunk(ChatChunkDto chunk, EventSink<domain.ChatUpdate> sink) {
    if (chunk.message case final chunkMessage?) {
      // A tool-calling chunk skips content updates; the model handed back a
      // function invocation instead of text. Native Ollama tool calls omit
      // the id, so one is synthesized to key the result to its call.
      for (final call in chunkMessage.toolCalls ?? const <ToolCallDto>[]) {
        sink.add(
          domain.ChatUpdate(
            type: .tool,
            toolCallId: call.id ?? const Uuid().v4(),
            toolName: call.function.name,
            toolArguments: _argumentsForDomain(call.function.arguments),
          ),
        );
      }
      final content = chunkMessage.content;
      final thinking = chunkMessage.thinking;
      if ((content != null && content.isNotEmpty) ||
          (thinking != null && thinking.isNotEmpty)) {
        // Thinking-capable models stream their reasoning before (or instead
        // of) the answer text.
        final type = chunkMessage.role == 'assistant'
            ? domain.ChatUpdateType.response
            : domain.ChatUpdateType.partial;
        sink.add(
          domain.ChatUpdate(
            type: type,
            content: content,
            thinking: thinking,
            done: chunk.done,
          ),
        );
      }
    }
    if (!chunk.done) return false;
    sink.add(
      domain.ChatUpdate(type: .complete, done: true, usage: _usage(chunk)),
    );
    return true;
  }

  @override
  Future<int?> contextLength(String modelName) async {
    final running = await _client.ps();
    for (final model in running) {
      if (model.name == modelName || model.model == modelName) {
        return model.contextLength;
      }
    }
    return null;
  }

  domain.TokenUsage? _usage(ChatChunkDto chunk) {
    final prompt = chunk.promptEvalCount;
    final completion = chunk.evalCount;
    if (prompt == null && completion == null) return null;
    return domain.TokenUsage(
      promptTokens: prompt,
      completionTokens: completion,
    );
  }
}
