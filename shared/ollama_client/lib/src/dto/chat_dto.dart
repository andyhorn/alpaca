import 'package:json_annotation/json_annotation.dart';

part 'chat_dto.g.dart';

/// A function call requested by the model.
@JsonSerializable(fieldRename: FieldRename.snake)
class FunctionCallDto {
  const FunctionCallDto({required this.name, required this.arguments});

  factory FunctionCallDto.fromJson(Map<String, dynamic> json) =>
      _$FunctionCallDtoFromJson(json);

  Map<String, dynamic> toJson() => _$FunctionCallDtoToJson(this);

  final String name;

  /// The call arguments. Ollama has sent this both as a JSON-encoded string
  /// and as a decoded JSON object (map or list), depending on endpoint and
  /// version — accept either.
  final Object? arguments;
}

/// A tool call attached to a chat message.
///
/// Ollama's native tool calls omit [id] and [type]; the OpenAI-compatible
/// shape fills both.
@JsonSerializable(fieldRename: FieldRename.snake)
class ToolCallDto {
  const ToolCallDto({this.id, this.type, required this.function});

  factory ToolCallDto.fromJson(Map<String, dynamic> json) =>
      _$ToolCallDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ToolCallDtoToJson(this);

  final String? id;
  final String? type;
  final FunctionCallDto function;
}

/// A chat message in a `POST /api/chat` request or response.
@JsonSerializable(fieldRename: FieldRename.snake)
class ChatMessageDto {
  const ChatMessageDto({
    required this.role,
    this.content,
    this.thinking,
    this.toolCalls,
    this.name,
  });

  factory ChatMessageDto.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ChatMessageDtoToJson(this);

  /// One of `system`, `user`, `assistant`, or `tool`.
  final String role;

  /// The message content; absent on some assistant tool-call messages.
  final String? content;

  /// The model's reasoning trace, streamed by thinking-capable models before
  /// (or instead of) [content]. Display-only; not sent back to the server.
  final String? thinking;

  final List<ToolCallDto>? toolCalls;

  final String? name;
}

/// A function the model may call, for the Ollama tools API.
@JsonSerializable(fieldRename: FieldRename.snake)
class ToolFunctionDto {
  const ToolFunctionDto({
    required this.name,
    this.description,
    this.parameters,
  });

  factory ToolFunctionDto.fromJson(Map<String, dynamic> json) =>
      _$ToolFunctionDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ToolFunctionDtoToJson(this);

  final String name;
  final String? description;

  /// A JSON schema describing the function parameters.
  final Map<String, dynamic>? parameters;
}

/// A tool available to the model.
@JsonSerializable(fieldRename: FieldRename.snake)
class ToolDto {
  const ToolDto({this.type = 'function', required this.function});

  factory ToolDto.fromJson(Map<String, dynamic> json) => _$ToolDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ToolDtoToJson(this);

  final String type;
  final ToolFunctionDto function;
}

/// A request to `POST /api/chat`.
@JsonSerializable(fieldRename: FieldRename.snake)
class ChatRequestDto {
  const ChatRequestDto({
    required this.model,
    required this.messages,
    this.stream = true,
    this.tools,
  });

  factory ChatRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ChatRequestDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ChatRequestDtoToJson(this);

  final String model;
  final List<ChatMessageDto> messages;
  final bool stream;
  final List<ToolDto>? tools;
}

/// A chunk streamed by `POST /api/chat`.
@JsonSerializable(fieldRename: FieldRename.snake)
class ChatChunkDto {
  const ChatChunkDto({
    required this.model,
    this.message,
    required this.done,
    this.doneReason,
    this.promptEvalCount,
    this.evalCount,
  });

  factory ChatChunkDto.fromJson(Map<String, dynamic> json) =>
      _$ChatChunkDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ChatChunkDtoToJson(this);

  final String model;
  final ChatMessageDto? message;
  final bool done;
  final String? doneReason;

  /// Prompt tokens processed for this request. Sent only on the final chunk,
  /// and omitted by the server when zero.
  final int? promptEvalCount;

  /// Tokens generated for this request. Sent only on the final chunk.
  final int? evalCount;
}
