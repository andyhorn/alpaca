import 'package:flutter_test/flutter_test.dart';
import 'package:ollama_client/ollama_client.dart';

void main() {
  group('PullRequestDto', () {
    test('serializes to the wire format', () {
      final dto = const PullRequestDto(model: 'llama3');

      expect(dto.toJson(), {'model': 'llama3', 'stream': true});
    });

    test('deserializes, defaulting stream to true', () {
      final dto = PullRequestDto.fromJson({'model': 'llama3'});

      expect(dto.model, 'llama3');
      expect(dto.stream, isTrue);
    });
  });

  group('PullProgressDto', () {
    test('round-trips all fields', () {
      const dto = PullProgressDto(
        status: 'downloading',
        digest: 'sha256:abc',
        total: 100,
        completed: 25,
      );

      final restored = PullProgressDto.fromJson(dto.toJson());

      expect(restored.status, 'downloading');
      expect(restored.digest, 'sha256:abc');
      expect(restored.total, 100);
      expect(restored.completed, 25);
      expect(restored.error, isNull);
      expect(restored.isComplete, isFalse);
    });

    test('toJson keeps absent fields as null', () {
      const dto = PullProgressDto(status: 'success');

      expect(
        dto.toJson(),
        {
          'status': 'success',
          'digest': null,
          'total': null,
          'completed': null,
          'error': null,
        },
      );
    });
  });

  group('DeleteModelRequestDto', () {
    test('round-trips the model name', () {
      final dto = const DeleteModelRequestDto(model: 'llama3');

      expect(dto.toJson(), {'model': 'llama3'});
      expect(DeleteModelRequestDto.fromJson(dto.toJson()).model, 'llama3');
    });
  });

  group('GenerateRequestDto', () {
    test('serializes with snake_case keys and defaults', () {
      final dto = const GenerateRequestDto(model: 'llama3', prompt: 'Hi');

      expect(
        dto.toJson(),
        {
          'model': 'llama3',
          'prompt': 'Hi',
          'images': null,
          'stream': true,
        },
      );
    });

    test('round-trips images', () {
      final dto = const GenerateRequestDto(
        model: 'llava',
        prompt: 'What is this?',
        images: ['aGVsbG8='],
      );

      final restored = GenerateRequestDto.fromJson(dto.toJson());

      expect(restored.images, ['aGVsbG8=']);
      expect(restored.stream, isTrue);
    });
  });

  group('GenerateChunkDto', () {
    test('round-trips without a done reason', () {
      final dto = const GenerateChunkDto(
        model: 'llama3',
        response: 'Once',
        done: false,
      );

      final restored = GenerateChunkDto.fromJson(dto.toJson());

      expect(restored.model, 'llama3');
      expect(restored.response, 'Once');
      expect(restored.done, isFalse);
      expect(restored.doneReason, isNull);
    });

    test('serializes the done reason in snake_case', () {
      final dto = const GenerateChunkDto(
        model: 'llama3',
        response: '',
        done: true,
        doneReason: 'stop',
      );

      expect(dto.toJson()['done_reason'], 'stop');
    });
  });

  group('FunctionCallDto', () {
    test('round-trips name and arguments', () {
      final dto = const FunctionCallDto(name: 'web_fetch', arguments: '{}');

      expect(dto.toJson(), {'name': 'web_fetch', 'arguments': '{}'});
      final restored = FunctionCallDto.fromJson(dto.toJson());

      expect(restored.name, 'web_fetch');
      expect(restored.arguments, '{}');
    });
  });

  group('ToolCallDto', () {
    test('round-trips with a nested function call', () {
      final dto = const ToolCallDto(
        id: 'tc1',
        type: 'function',
        function: FunctionCallDto(name: 'web_fetch', arguments: '{"url":"x"}'),
      );

      expect(
        dto.toJson(),
        {
          'id': 'tc1',
          'type': 'function',
          'function': {'name': 'web_fetch', 'arguments': '{"url":"x"}'},
        },
      );
      final restored = ToolCallDto.fromJson(dto.toJson());

      expect(restored.id, 'tc1');
      expect(restored.function.name, 'web_fetch');
    });

    test('parses a native Ollama tool call without id or type', () {
      // Real /api/chat shape: no id, no type, arguments as a decoded object.
      final dto = ToolCallDto.fromJson({
        'function': {
          'name': 'web_fetch',
          'arguments': {'url': 'https://en.wikipedia.org/wiki/Flutter'},
        },
      });

      expect(dto.id, isNull);
      expect(dto.type, isNull);
      expect(dto.function.name, 'web_fetch');
      expect(dto.function.arguments, {
        'url': 'https://en.wikipedia.org/wiki/Flutter',
      });
    });
  });

  group('ChatMessageDto', () {
    test('round-trips tool calls in snake_case', () {
      final dto = ChatMessageDto(
        role: 'assistant',
        content: 'Fetching',
        toolCalls: const [
          ToolCallDto(
            id: 'tc1',
            type: 'function',
            function: FunctionCallDto(name: 'web_fetch', arguments: '{}'),
          ),
        ],
      );

      expect(
        dto.toJson()['tool_calls'],
        [
          {
            'id': 'tc1',
            'type': 'function',
            'function': {'name': 'web_fetch', 'arguments': '{}'},
          },
        ],
      );
      final restored = ChatMessageDto.fromJson(dto.toJson());

      expect(restored.role, 'assistant');
      expect(restored.toolCalls, hasLength(1));
      expect(restored.toolCalls!.single.function.name, 'web_fetch');
    });

    test('deserializes a plain user message', () {
      final dto = ChatMessageDto.fromJson({'role': 'user', 'content': 'Hi'});

      expect(dto.content, 'Hi');
      expect(dto.toolCalls, isNull);
      expect(dto.name, isNull);
    });
  });

  group('ToolFunctionDto', () {
    test('round-trips with parameters', () {
      final dto = const ToolFunctionDto(
        name: 'web_fetch',
        description: 'Fetch a web page',
        parameters: {'type': 'object'},
      );

      final restored = ToolFunctionDto.fromJson(dto.toJson());

      expect(restored.name, 'web_fetch');
      expect(restored.description, 'Fetch a web page');
      expect(restored.parameters, {'type': 'object'});
    });
  });

  group('ToolDto', () {
    test('defaults type to function when absent', () {
      final dto = ToolDto.fromJson(
        {'function': {'name': 'web_fetch'}},
      );

      expect(dto.type, 'function');
      expect(dto.function.name, 'web_fetch');
    });

    test('serializes the nested function', () {
      final dto = const ToolDto(
        function: ToolFunctionDto(name: 'web_fetch'),
      );

      expect(dto.toJson()['type'], 'function');
      expect(dto.toJson()['function'], {'name': 'web_fetch', 'description': null, 'parameters': null});
    });
  });

  group('ChatRequestDto', () {
    test('round-trips model, messages, stream, and tools', () {
      final dto = ChatRequestDto(
        model: 'llama3',
        messages: const [ChatMessageDto(role: 'user', content: 'Hi')],
        tools: const [ToolDto(function: ToolFunctionDto(name: 'web_fetch'))],
      );

      final restored = ChatRequestDto.fromJson(dto.toJson());

      expect(restored.model, 'llama3');
      expect(restored.messages, hasLength(1));
      expect(restored.messages.single.content, 'Hi');
      expect(restored.stream, isTrue);
      expect(restored.tools, hasLength(1));
      expect(restored.tools!.single.function.name, 'web_fetch');
    });

    test('defaults stream to true when absent', () {
      final dto = ChatRequestDto.fromJson(
        {'model': 'llama3', 'messages': <dynamic>[]},
      );

      expect(dto.stream, isTrue);
      expect(dto.messages, isEmpty);
    });
  });

  group('ChatChunkDto', () {
    test('round-trips with a message and done reason', () {
      final dto = ChatChunkDto(
        model: 'llama3',
        message: const ChatMessageDto(role: 'assistant', content: 'Hello'),
        done: true,
        doneReason: 'stop',
      );

      expect(dto.toJson()['done_reason'], 'stop');
      final restored = ChatChunkDto.fromJson(dto.toJson());

      expect(restored.done, isTrue);
      expect(restored.message?.content, 'Hello');
      expect(restored.doneReason, 'stop');
    });

    test('reads prompt and completion counts from a done chunk', () {
      final dto = ChatChunkDto.fromJson({
        'model': 'llama3',
        'done': true,
        'prompt_eval_count': 26,
        'eval_count': 298,
      });

      expect(dto.promptEvalCount, 26);
      expect(dto.evalCount, 298);
    });

    test('reads a done chunk with only the prompt count', () {
      final dto = ChatChunkDto.fromJson({
        'model': 'llama3',
        'done': true,
        'prompt_eval_count': 26,
      });

      expect(dto.promptEvalCount, 26);
      expect(dto.evalCount, isNull);
    });

    test('reads a done chunk with only the completion count', () {
      final dto = ChatChunkDto.fromJson({
        'model': 'llama3',
        'done': true,
        'eval_count': 298,
      });

      expect(dto.promptEvalCount, isNull);
      expect(dto.evalCount, 298);
    });

    test('leaves both counts null when the chunk reports neither', () {
      final dto = ChatChunkDto.fromJson({'model': 'llama3', 'done': true});

      expect(dto.promptEvalCount, isNull);
      expect(dto.evalCount, isNull);
    });
  });

  group('RunningModelDto', () {
    test('reads the context length', () {
      final dto = RunningModelDto.fromJson({
        'name': 'llama3:latest',
        'model': 'llama3:latest',
        'context_length': 4096,
      });

      expect(dto.name, 'llama3:latest');
      expect(dto.model, 'llama3:latest');
      expect(dto.contextLength, 4096);
    });

    test('leaves the context length null when absent', () {
      final dto = RunningModelDto.fromJson({
        'name': 'llama3:latest',
        'model': 'llama3:latest',
      });

      expect(dto.contextLength, isNull);
    });
  });

  group('ModelDetailsDto', () {
    test('round-trips in snake_case', () {
      final dto = const ModelDetailsDto(
        parentModel: 'base',
        format: 'gguf',
        family: 'llama',
        families: ['llama', 'gpt'],
        parameterSize: '8B',
        quantizationLevel: 'Q4_0',
      );

      expect(dto.toJson()['parent_model'], 'base');
      expect(dto.toJson()['parameter_size'], '8B');
      expect(dto.toJson()['quantization_level'], 'Q4_0');

      final restored = ModelDetailsDto.fromJson(dto.toJson());

      expect(restored.families, ['llama', 'gpt']);
      expect(restored.parameterSize, '8B');
    });
  });

  group('OllamaModelDto', () {
    test('round-trips with details and an ISO-8601 timestamp', () {
      final dto = OllamaModelDto(
        name: 'llama3:latest',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2024, 11, 4, 12, 34, 56, 123),
        size: 4700000000,
        digest: 'sha256:abc',
        details: const ModelDetailsDto(family: 'llama'),
      );

      final json = dto.toJson();
      expect(json['modified_at'], '2024-11-04T12:34:56.123Z');

      final restored = OllamaModelDto.fromJson(json);

      expect(restored.name, 'llama3:latest');
      expect(restored.modifiedAt, DateTime.utc(2024, 11, 4, 12, 34, 56, 123));
      expect(restored.details?.family, 'llama');
    });

    test('serializes without details', () {
      final dto = OllamaModelDto(
        name: 'mistral',
        model: 'mistral:latest',
        modifiedAt: DateTime.utc(2024, 11, 4),
        size: 600000000,
        digest: 'sha256:def',
      );

      final restored = OllamaModelDto.fromJson(dto.toJson());

      expect(restored.details, isNull);
      expect(restored.size, 600000000);
    });
  });
}
