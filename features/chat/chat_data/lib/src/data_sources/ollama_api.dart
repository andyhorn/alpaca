import 'package:json_annotation/json_annotation.dart';

part 'ollama_api.g.dart';

@JsonSerializable()
class ChatCompletionRequest {
  final String model;
  final List<ChatMessage> messages;
  final bool? stream;

  ChatCompletionRequest({
    required this.model,
    required this.messages,
    this.stream = true,
  });

  factory ChatCompletionRequest.fromJson(Map<String, dynamic> json) =>
      _$ChatCompletionRequestFromJson(json);
  Map<String, dynamic> toJson() => _$ChatCompletionRequestToJson(this);
}

@JsonSerializable()
class ChatMessage {
  final String role;
  final String content;
  final List<ToolCallDto>? toolCalls;
  final String? name;

  ChatMessage({
    required this.role,
    required this.content,
    this.toolCalls,
    this.name,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageFromJson(json);
  Map<String, dynamic> toJson() => _$ChatMessageToJson(this);
}

@JsonSerializable()
class ToolCallDto {
  final String id;
  final String type;
  final FunctionCall function;

  ToolCallDto({required this.id, required this.type, required this.function});

  factory ToolCallDto.fromJson(Map<String, dynamic> json) =>
      _$ToolCallDtoFromJson(json);
  Map<String, dynamic> toJson() => _$ToolCallDtoToJson(this);
}

@JsonSerializable()
class FunctionCall {
  final String name;
  final String arguments;

  FunctionCall({required this.name, required this.arguments});

  factory FunctionCall.fromJson(Map<String, dynamic> json) =>
      _$FunctionCallFromJson(json);
  Map<String, dynamic> toJson() => _$FunctionCallToJson(this);
}

@JsonSerializable()
class ToolResultDto {
  final String toolCallId;
  final String content;

  ToolResultDto({required this.toolCallId, required this.content});

  factory ToolResultDto.fromJson(Map<String, dynamic> json) =>
      _$ToolResultDtoFromJson(json);
  Map<String, dynamic> toJson() => _$ToolResultDtoToJson(this);
}

@JsonSerializable()
class ChatCompletionResponse {
  final String id;
  final String model;
  final List<ChatMessage> choices;
  final bool done;

  ChatCompletionResponse({
    required this.id,
    required this.model,
    required this.choices,
    required this.done,
  });

  factory ChatCompletionResponse.fromJson(Map<String, dynamic> json) =>
      _$ChatCompletionResponseFromJson(json);
  Map<String, dynamic> toJson() => _$ChatCompletionResponseToJson(this);
}

@JsonSerializable()
class ModelsResponse {
  final List<OllamaModelDto> models;

  ModelsResponse({required this.models});

  factory ModelsResponse.fromJson(Map<String, dynamic> json) =>
      _$ModelsResponseFromJson(json);
  Map<String, dynamic> toJson() => _$ModelsResponseToJson(this);
}

@JsonSerializable()
class OllamaModelDto {
  final String name;
  final String model;
  final DateTime modifiedAt;
  final int size;
  final String digest;
  final ModelDetailsDto? details;

  OllamaModelDto({
    required this.name,
    required this.model,
    required this.modifiedAt,
    required this.size,
    required this.digest,
    this.details,
  });

  factory OllamaModelDto.fromJson(Map<String, dynamic> json) =>
      _$OllamaModelDtoFromJson(json);
  Map<String, dynamic> toJson() => _$OllamaModelDtoToJson(this);
}

@JsonSerializable()
class ModelDetailsDto {
  final String? parentModel;
  final String? format;
  final String? family;
  final List<String>? families;
  final String? parameterSize;
  final String? quantizationLevel;

  ModelDetailsDto({
    this.parentModel,
    this.format,
    this.family,
    this.families,
    this.parameterSize,
    this.quantizationLevel,
  });

  factory ModelDetailsDto.fromJson(Map<String, dynamic> json) =>
      _$ModelDetailsDtoFromJson(json);
  Map<String, dynamic> toJson() => _$ModelDetailsDtoToJson(this);
}
