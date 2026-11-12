import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lm_studio_client/lm_studio_client.dart';

import 'support/fixtures.dart';

void main() {
  group('LmStudioModelDto', () {
    final models = (jsonDecode(fixture('native_models.json'))['models'] as List)
        .map((m) => LmStudioModelDto.fromJson(m as Map<String, dynamic>))
        .toList();

    test('parses an unloaded LLM from native_models.json', () {
      final model = models[0];

      expect(model.key, 'prism-ml/bonsai-27b');
      expect(model.type, 'llm');
      expect(model.displayName, 'Bonsai 27B');
      expect(model.sizeBytes, 8521076756);
      expect(model.maxContextLength, 262144);
      expect(model.format, 'mlx');
      expect(model.quantization?.name, '2bit');
      expect(model.capabilities?.trainedForToolUse, isTrue);
      expect(model.capabilities?.vision, isTrue);
      expect(model.loadedInstances, isEmpty);
      expect(model.isLoaded, isFalse);
    });

    test('parses a loaded instance and its config', () {
      final model = models[1];

      expect(model.isLoaded, isTrue);
      expect(model.loadedInstances.single.id, 'qwen/qwen3.5-9b');
      expect(model.loadedInstances.single.config?.contextLength, 8192);
      expect(model.loadedInstances.single.config?.parallel, 4);
    });

    test('parses an embedding model that lacks LLM-only fields', () {
      final model = models[2];

      expect(model.type, 'embedding');
      expect(model.architecture, isNull);
      expect(model.capabilities, isNull);
      expect(model.paramsString, isNull);
    });

    test('needs only key and type', () {
      final model = LmStudioModelDto.fromJson({'key': 'a', 'type': 'llm'});

      expect(model.loadedInstances, isEmpty);
      expect(model.maxContextLength, isNull);
      expect(model.displayName, isNull);
    });

    test('ignores unknown fields', () {
      final model = LmStudioModelDto.fromJson({
        'key': 'a',
        'type': 'llm',
        'something_new': {'x': 1},
      });

      expect(model.key, 'a');
    });

    test('round-trips through toJson with snake_case keys', () {
      final json = models[1].toJson();

      expect(json['max_context_length'], 262144);
      expect(json['loaded_instances'], isA<List>());
      expect(LmStudioModelDto.fromJson(json).key, 'qwen/qwen3.5-9b');
    });
  });

  group('load and unload DTOs', () {
    test('parses load_response.json', () {
      final dto = LoadModelResponseDto.fromJson(
        jsonDecode(fixture('load_response.json')) as Map<String, dynamic>,
      );

      expect(dto.instanceId, 'qwen/qwen3.5-9b');
      expect(dto.status, 'loaded');
      expect(dto.type, 'llm');
      expect(dto.loadTimeSeconds, 6.623);
      expect(dto.loadConfig?.contextLength, 8192);
    });

    test('parses unload_response.json', () {
      final dto = UnloadModelResponseDto.fromJson(
        jsonDecode(fixture('unload_response.json')) as Map<String, dynamic>,
      );

      expect(dto.instanceId, 'prism-ml/bonsai-27b');
    });

    test('the load request omits an unset context length', () {
      expect(const LoadModelRequestDto(model: 'a').toJson(), {'model': 'a'});
      expect(
        const LoadModelRequestDto(model: 'a', contextLength: 4096).toJson(),
        {'model': 'a', 'context_length': 4096},
      );
    });

    test('the unload request carries the instance id', () {
      expect(const UnloadModelRequestDto(instanceId: 'a:2').toJson(), {
        'instance_id': 'a:2',
      });
    });
  });

  group('chat request DTOs', () {
    test('serializes string tool arguments and tool_call_id', () {
      const request = ChatRequestDto(
        model: 'm',
        messages: [
          ChatMessageDto(
            role: 'assistant',
            toolCalls: [
              ToolCallDto(
                id: 'call_1',
                function: ToolCallFunctionDto(
                  name: 'get_weather',
                  arguments: '{"city":"Paris"}',
                ),
              ),
            ],
          ),
          ChatMessageDto(role: 'tool', content: 'sunny', toolCallId: 'call_1'),
        ],
      );

      final json = jsonDecode(jsonEncode(request.toJson())) as Map;

      expect(json['stream'], isTrue);
      final messages = json['messages'] as List;
      final assistant = messages[0] as Map;
      expect(assistant.containsKey('content'), isTrue);
      expect(assistant['content'], isNull);
      final call = (assistant['tool_calls'] as List).single as Map;
      expect(call['id'], 'call_1');
      expect(call['type'], 'function');
      expect((call['function'] as Map)['arguments'], '{"city":"Paris"}');
      expect((messages[1] as Map)['tool_call_id'], 'call_1');
      expect(json.containsKey('tools'), isFalse);
    });

    test('serializes stream_options', () {
      const request = ChatRequestDto(
        model: 'm',
        messages: [],
        streamOptions: StreamOptionsDto(),
      );

      final json = jsonDecode(jsonEncode(request.toJson())) as Map;

      expect(json['stream_options'], {'include_usage': true});
    });

    test('omits stream_options when none is set', () {
      const request = ChatRequestDto(model: 'm', messages: []);

      expect(request.toJson().containsKey('stream_options'), isFalse);
    });

    test('parses usage tokens', () {
      final usage = UsageDto.fromJson({
        'prompt_tokens': 24,
        'completion_tokens': 119,
        'total_tokens': 143,
      });

      expect(usage.promptTokens, 24);
      expect(usage.completionTokens, 119);
    });

    test('serializes tool definitions', () {
      const request = ChatRequestDto(
        model: 'm',
        messages: [],
        tools: [
          ToolDto(
            function: ToolFunctionDto(
              name: 'f',
              description: 'd',
              parameters: {'type': 'object'},
            ),
          ),
        ],
      );

      final json = request.toJson();

      expect(jsonDecode(jsonEncode(json['tools'])), [
        {
          'type': 'function',
          'function': {
            'name': 'f',
            'description': 'd',
            'parameters': {'type': 'object'},
          },
        },
      ]);
    });
  });
}
