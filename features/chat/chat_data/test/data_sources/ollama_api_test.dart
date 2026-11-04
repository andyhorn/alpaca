import 'package:chat_data/chat_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChatCompletionRequest', () {
    test('serializes to and from JSON', () {
      final request = ChatCompletionRequest(
        model: 'llama3',
        messages: [
          ChatMessage(role: 'user', content: 'Hello'),
        ],
      );

      final json = request.toJson();
      final restored = ChatCompletionRequest.fromJson(json);

      expect(restored.model, equals('llama3'));
      expect(restored.messages, hasLength(1));
      expect(restored.messages.first.role, equals('user'));
      expect(restored.stream, isTrue);
    });

    test('defaults stream to true', () {
      final request = ChatCompletionRequest(
        model: 'llama3',
        messages: [],
      );

      expect(request.stream, isTrue);
    });
  });

  group('ChatMessage', () {
    test('serializes with tool calls', () {
      final message = ChatMessage(
        role: 'assistant',
        content: 'Calling tool',
        toolCalls: [
          ToolCallDto(
            id: 'tc-1',
            type: 'function',
            function: FunctionCall(name: 'search', arguments: '{}'),
          ),
        ],
      );

      final restored = ChatMessage.fromJson(message.toJson());

      expect(restored.toolCalls, hasLength(1));
      expect(restored.toolCalls!.first.function.name, equals('search'));
    });
  });

  group('ToolCallDto', () {
    test('serializes to and from JSON', () {
      final toolCall = ToolCallDto(
        id: 'tc-1',
        type: 'function',
        function: FunctionCall(name: 'weather', arguments: '{"city":"L"}'),
      );

      final restored = ToolCallDto.fromJson(toolCall.toJson());

      expect(restored.id, equals(toolCall.id));
      expect(restored.type, equals(toolCall.type));
      expect(restored.function.name, equals('weather'));
      expect(restored.function.arguments, equals('{"city":"L"}'));
    });
  });

  group('ToolResultDto', () {
    test('serializes to and from JSON', () {
      final result = ToolResultDto(toolCallId: 'tc-1', content: 'Done');

      final restored = ToolResultDto.fromJson(result.toJson());

      expect(restored.toolCallId, equals('tc-1'));
      expect(restored.content, equals('Done'));
    });
  });

  group('ChatCompletionResponse', () {
    test('serializes to and from JSON', () {
      final response = ChatCompletionResponse(
        id: 'resp-1',
        model: 'llama3',
        choices: [
          ChatMessage(role: 'assistant', content: 'Hi there'),
        ],
        done: true,
      );

      final restored = ChatCompletionResponse.fromJson(response.toJson());

      expect(restored.id, equals('resp-1'));
      expect(restored.done, isTrue);
      expect(restored.choices.first.content, equals('Hi there'));
    });
  });

  group('ModelsResponse', () {
    test('serializes model list with details', () {
      final response = ModelsResponse(
        models: [
          OllamaModelDto(
            name: 'llama3',
            model: 'llama3:latest',
            modifiedAt: DateTime.utc(2026, 1, 1),
            size: 1234,
            digest: 'abc',
            details: ModelDetailsDto(
              family: 'llama',
              parameterSize: '8B',
            ),
          ),
        ],
      );

      final restored = ModelsResponse.fromJson(response.toJson());

      expect(restored.models, hasLength(1));
      expect(restored.models.first.name, equals('llama3'));
      expect(restored.models.first.details?.family, equals('llama'));
    });
  });

  group('OllamaModelDto', () {
    test('serializes without details', () {
      final model = OllamaModelDto(
        name: 'mistral',
        model: 'mistral:latest',
        modifiedAt: DateTime.utc(2026, 2, 2),
        size: 5678,
        digest: 'def',
      );

      final restored = OllamaModelDto.fromJson(model.toJson());

      expect(restored.details, isNull);
      expect(restored.size, equals(5678));
    });
  });
}
