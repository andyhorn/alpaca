import 'package:json_annotation/json_annotation.dart';

part 'chat_dto.g.dart';

/// The function part of a tool call.
@JsonSerializable(includeIfNull: false)
class ToolCallFunctionDto {
  const ToolCallFunctionDto({required this.name, this.arguments = ''});

  factory ToolCallFunctionDto.fromJson(Map<String, dynamic> json) =>
      _$ToolCallFunctionDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ToolCallFunctionDtoToJson(this);

  final String name;

  /// The arguments as a JSON-encoded string, as the OpenAI contract requires.
  final String arguments;
}

/// A tool call requested by the model.
@JsonSerializable(includeIfNull: false)
class ToolCallDto {
  const ToolCallDto({this.id, this.type = 'function', required this.function});

  factory ToolCallDto.fromJson(Map<String, dynamic> json) =>
      _$ToolCallDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ToolCallDtoToJson(this);

  final String? id;

  final String type;

  final ToolCallFunctionDto function;
}

/// One message of a chat request.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class ChatMessageDto {
  const ChatMessageDto({
    required this.role,
    this.content,
    this.toolCalls,
    this.toolCallId,
  });

  factory ChatMessageDto.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ChatMessageDtoToJson(this);

  final String role;

  /// The text. A null value is still written as `"content": null`, the form
  /// an assistant turn that only calls tools may need; the chat mapper
  /// currently always sends a string.
  @JsonKey(includeIfNull: true)
  final String? content;

  final List<ToolCallDto>? toolCalls;

  /// For `tool` messages, the id of the call being answered.
  final String? toolCallId;
}

/// The function part of a tool definition.
@JsonSerializable(includeIfNull: false)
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

  /// A JSON Schema describing the arguments.
  final Map<String, dynamic>? parameters;
}

/// A tool the model may call.
@JsonSerializable(includeIfNull: false)
class ToolDto {
  const ToolDto({this.type = 'function', required this.function});

  factory ToolDto.fromJson(Map<String, dynamic> json) =>
      _$ToolDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ToolDtoToJson(this);

  final String type;
  final ToolFunctionDto function;
}

/// The `stream_options` of a streaming chat request.
@JsonSerializable(fieldRename: FieldRename.snake)
class StreamOptionsDto {
  const StreamOptionsDto({this.includeUsage = true});

  factory StreamOptionsDto.fromJson(Map<String, dynamic> json) =>
      _$StreamOptionsDtoFromJson(json);

  Map<String, dynamic> toJson() => _$StreamOptionsDtoToJson(this);

  /// Asks the server to append a final chunk with token usage.
  final bool includeUsage;
}

/// The body of `POST /v1/chat/completions`.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class ChatRequestDto {
  const ChatRequestDto({
    required this.model,
    required this.messages,
    this.stream = true,
    this.streamOptions,
    this.tools,
  });

  factory ChatRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ChatRequestDtoFromJson(json);

  Map<String, dynamic> toJson() => _$ChatRequestDtoToJson(this);

  final String model;
  final List<ChatMessageDto> messages;
  final bool stream;
  final StreamOptionsDto? streamOptions;
  final List<ToolDto>? tools;
}

/// Token counts the server reports for a chat completion.
@JsonSerializable(fieldRename: FieldRename.snake)
class UsageDto {
  const UsageDto({this.promptTokens, this.completionTokens});

  factory UsageDto.fromJson(Map<String, dynamic> json) =>
      _$UsageDtoFromJson(json);

  Map<String, dynamic> toJson() => _$UsageDtoToJson(this);

  /// Tokens in the prompt; null when the server leaves it out.
  final int? promptTokens;

  /// Tokens generated; null when the server leaves it out.
  final int? completionTokens;
}

/// One update from a streamed chat completion.
///
/// Content and reasoning arrive as they are generated. [toolCalls] is only
/// ever filled on the update that carries the finish reason, fully assembled.
class LmStudioChatEvent {
  const LmStudioChatEvent({
    this.model,
    this.content,
    this.reasoning,
    this.toolCalls = const [],
    this.finishReason,
    this.usage,
  });

  /// The id of the model that actually served the response.
  final String? model;

  /// A fragment of the answer, from `delta.content`.
  final String? content;

  /// A fragment of the model's thinking, from `delta.reasoning_content`.
  final String? reasoning;

  /// Complete tool calls, in the order the model made them.
  final List<ToolCallDto> toolCalls;

  /// Why generation stopped, when this update ends the turn.
  final String? finishReason;

  /// Token usage, on the update that reports it. Servers send it either on
  /// the finish update or on a trailing update with no other content.
  final UsageDto? usage;
}
