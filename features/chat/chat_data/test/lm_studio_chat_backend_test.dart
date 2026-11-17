import 'dart:async';

import 'package:chat_data/chat_data.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeLmStudioClient extends LmStudioClient {
  _FakeLmStudioClient() : super(Uri.parse('http://localhost:1234'));

  List<LmStudioModelDto> models = [];
  Object? listModelsError;
  List<LmStudioChatEvent> events = [];
  Stream<LmStudioChatEvent>? eventStream;
  List<ChatMessageDto>? lastMessages;
  List<ToolDto>? lastTools;
  String? lastModel;

  @override
  Future<List<LmStudioModelDto>> listModels() async {
    if (listModelsError case final error?) throw error;
    return models;
  }

  @override
  Stream<LmStudioChatEvent> chat({
    required String model,
    required List<ChatMessageDto> messages,
    List<ToolDto>? tools,
  }) {
    lastModel = model;
    lastMessages = messages;
    lastTools = tools;
    return eventStream ?? Stream.fromIterable(events);
  }
}

const _finish = LmStudioChatEvent(finishReason: 'stop');

void main() {
  late _FakeLmStudioClient client;
  late LmStudioChatBackend backend;

  setUp(() {
    client = _FakeLmStudioClient();
    backend = LmStudioChatBackend(client);
  });

  group('LmStudioChatBackend', () {
    test('listModels maps keys, leaving modifiedAt and digest null', () async {
      client.models = [
        const LmStudioModelDto(
          key: 'qwen/qwen3.5-9b',
          type: 'llm',
          sizeBytes: 5977257833,
          paramsString: '9B',
          architecture: 'qwen3_5',
          format: 'mlx',
          quantization: QuantizationDto(name: '4bit'),
        ),
      ];

      final models = await backend.listModels();

      expect(models, hasLength(1));
      expect(models.single.name, 'qwen/qwen3.5-9b');
      expect(models.single.model, 'qwen/qwen3.5-9b');
      expect(models.single.size, 5977257833);
      expect(models.single.modifiedAt, isNull);
      expect(models.single.digest, isNull);
      expect(models.single.details?.parameterSize, '9B');
      expect(models.single.details?.quantizationLevel, '4bit');
    });

    test('strips the :n instance suffix from servedBy', () async {
      client.events = [
        const LmStudioChatEvent(model: 'qwen/qwen3.5-9b:2', content: 'Hi'),
        _finish,
      ];

      final updates = await backend
          .sendMessage(message: 'Hello', modelName: 'qwen/qwen3.5-9b')
          .toList();

      expect(updates.first.servedBy, 'qwen/qwen3.5-9b');
      expect(updates.first.content, 'Hi');
    });

    test('leaves a model id without a suffix unchanged', () async {
      client.events = [
        const LmStudioChatEvent(model: 'qwen/qwen3.5-9b', content: 'Hi'),
      ];

      final updates = await backend
          .sendMessage(message: 'Hello', modelName: 'qwen/qwen3.5-9b')
          .toList();

      expect(updates, hasLength(2));
      expect(updates.first.servedBy, 'qwen/qwen3.5-9b');
      expect(updates.last.isComplete, isTrue);
    });

    test('reads usage from the finish event', () async {
      client.events = [
        const LmStudioChatEvent(content: 'Hi'),
        const LmStudioChatEvent(
          finishReason: 'stop',
          usage: UsageDto(promptTokens: 24, completionTokens: 119),
        ),
      ];

      final updates = await backend
          .sendMessage(message: 'Hello', modelName: 'm')
          .toList();

      expect(updates.last.type, domain.ChatUpdateType.complete);
      expect(updates.last.usage?.promptTokens, 24);
      expect(updates.last.usage?.completionTokens, 119);
    });

    test('reads a trailing usage event after the finish reason', () async {
      client.events = [
        const LmStudioChatEvent(content: 'Hi'),
        _finish,
        const LmStudioChatEvent(
          usage: UsageDto(promptTokens: 24, completionTokens: 119),
        ),
      ];

      final updates = await backend
          .sendMessage(message: 'Hello', modelName: 'm')
          .toList();

      final completes = updates.where((update) => update.isComplete).toList();
      expect(completes, hasLength(1));
      expect(updates.last, same(completes.single));
      expect(completes.single.usage?.promptTokens, 24);
      expect(completes.single.usage?.completionTokens, 119);
    });

    test('completes with no usage when the server reports none', () async {
      client.events = [const LmStudioChatEvent(content: 'Hi'), _finish];

      final updates = await backend
          .sendMessage(message: 'Hello', modelName: 'm')
          .toList();

      expect(updates.last.isComplete, isTrue);
      expect(updates.last.usage, isNull);
    });

    test('completes with no usage when the server reports no counts', () async {
      client.events = [
        const LmStudioChatEvent(content: 'Hi'),
        const LmStudioChatEvent(finishReason: 'stop', usage: UsageDto()),
      ];

      final updates = await backend
          .sendMessage(message: 'Hello', modelName: 'm')
          .toList();

      expect(updates.last.isComplete, isTrue);
      expect(updates.last.usage, isNull);
    });

    test('maps reasoning to thinking and sets servedBy on it', () async {
      client.events = [
        const LmStudioChatEvent(model: 'm:3', reasoning: 'Let me think'),
        const LmStudioChatEvent(model: 'm:3', content: 'Answer'),
        _finish,
      ];

      final updates = await backend
          .sendMessage(message: 'Hello', modelName: 'm')
          .toList();

      expect(updates[0].type, domain.ChatUpdateType.response);
      expect(updates[0].thinking, 'Let me think');
      expect(updates[0].content, isNull);
      expect(updates[0].servedBy, 'm');
      expect(updates[1].content, 'Answer');
      expect(updates.last.type, domain.ChatUpdateType.complete);
      expect(updates.last.done, isTrue);
    });

    test('sends a leading system message for a non-blank prompt', () async {
      client.events = [_finish];

      await backend
          .sendMessage(
            message: 'Hello',
            modelName: 'm',
            systemPrompt: 'Be brief.',
          )
          .toList();

      expect(client.lastModel, 'm');
      final messages = client.lastMessages!;
      expect(messages.map((m) => m.role), ['system', 'user']);
      expect(messages.first.content, 'Be brief.');
    });

    test('sends no system message for a blank prompt', () async {
      client.events = [_finish];

      await backend
          .sendMessage(message: 'Hello', modelName: 'm', systemPrompt: '  ')
          .toList();

      expect(client.lastMessages!.map((m) => m.role), ['user']);
    });

    test('sends no user turn for an empty message', () async {
      client.events = [_finish];

      await backend.sendMessage(message: '', modelName: 'm').toList();

      expect(client.lastMessages, isEmpty);
    });

    test('sends string arguments, a string content and tool_call_id', () async {
      client.events = [_finish];
      final history = [
        domain.Message(role: .user, content: 'Fetch it'),
        domain.Message(
          role: .assistant,
          content: '',
          toolCalls: [
            domain.ToolCall(
              id: 'call_1',
              name: 'web_fetch',
              arguments: '{"url":"https://example.com"}',
            ),
          ],
        ),
        domain.Message(
          role: .tool,
          content: 'page',
          toolResults: const [
            domain.ToolResult(toolCallId: 'call_1', content: 'page'),
          ],
        ),
      ];

      await backend
          .sendMessage(message: '', modelName: 'm', history: history)
          .toList();

      final json = [for (final m in client.lastMessages!) m.toJson()];
      expect(json[1]['content'], '');
      final calls = json[1]['tool_calls'] as List<dynamic>;
      final call = calls.single as Map<String, dynamic>;
      expect(call['id'], 'call_1');
      final function = call['function'] as Map<String, dynamic>;
      expect(function['name'], 'web_fetch');
      expect(function['arguments'], isA<String>());
      expect(function['arguments'], '{"url":"https://example.com"}');
      expect(json[2]['role'], 'tool');
      expect(json[2]['tool_call_id'], 'call_1');
      expect(json[2]['content'], 'page');
    });

    test('advertises requested tools and none for a plain call', () async {
      client.events = [_finish];

      await backend.sendMessage(message: 'Hi', modelName: 'm').toList();
      expect(client.lastTools, isNull);

      await backend
          .sendMessage(
            message: 'Hi',
            modelName: 'm',
            tools: const [
              domain.ToolSpec(
                name: 'web_fetch',
                description: 'Fetch a page',
                parameters: {'type': 'object'},
              ),
            ],
          )
          .toList();
      expect(client.lastTools!.single.function.name, 'web_fetch');
      expect(client.lastTools!.single.function.parameters, {'type': 'object'});
    });

    test(
      'yields assembled tool calls with their ids and string arguments',
      () async {
        client.events = [
          const LmStudioChatEvent(
            model: 'm',
            toolCalls: [
              ToolCallDto(
                id: 'call_9',
                function: ToolCallFunctionDto(
                  name: 'web_fetch',
                  arguments: '{"url":"https://example.com"}',
                ),
              ),
            ],
            finishReason: 'tool_calls',
          ),
        ];

        final updates = await backend
            .sendMessage(message: 'Hi', modelName: 'm')
            .toList();

        expect(updates.first.type, domain.ChatUpdateType.tool);
        expect(updates.first.toolCallId, 'call_9');
        expect(updates.first.toolName, 'web_fetch');
        expect(updates.first.toolArguments, '{"url":"https://example.com"}');
        expect(updates.last.type, domain.ChatUpdateType.complete);
      },
    );

    test('mints a tool call id when the server sent none', () async {
      client.events = [
        const LmStudioChatEvent(
          toolCalls: [
            ToolCallDto(function: ToolCallFunctionDto(name: 'web_fetch')),
          ],
          finishReason: 'tool_calls',
        ),
      ];

      final updates = await backend
          .sendMessage(message: 'Hi', modelName: 'm')
          .toList();

      expect(updates.first.toolCallId, isNotEmpty);
    });
  });

  group('LmStudioChatBackend.contextLength', () {
    LmStudioModelDto loaded(String key, List<LoadedInstanceDto> instances) {
      return LmStudioModelDto(
        key: key,
        type: 'llm',
        loadedInstances: instances,
      );
    }

    LoadedInstanceDto instance(String id, int? contextLength) {
      return LoadedInstanceDto(
        id: id,
        config: LoadConfigDto(contextLength: contextLength),
      );
    }

    test('returns the context length of the loaded instance', () async {
      client.models = [
        loaded('qwen/qwen3.5-9b', [instance('qwen/qwen3.5-9b', 8192)]),
      ];

      expect(await backend.contextLength('qwen/qwen3.5-9b'), 8192);
    });

    test('matches an instance id that carries a :n suffix', () async {
      client.models = [
        loaded('qwen/qwen3.5-9b', [instance('qwen/qwen3.5-9b:2', 16384)]),
      ];

      expect(await backend.contextLength('qwen/qwen3.5-9b'), 16384);
    });

    test('matches when the requested name carries a :n suffix', () async {
      client.models = [
        loaded('qwen/qwen3.5-9b', [instance('qwen/qwen3.5-9b', 8192)]),
      ];

      expect(await backend.contextLength('qwen/qwen3.5-9b:2'), 8192);
    });

    test('is null when the model is not loaded', () async {
      client.models = [loaded('qwen/qwen3.5-9b', const [])];

      expect(await backend.contextLength('qwen/qwen3.5-9b'), isNull);
    });

    test('is null for a model the server does not list', () async {
      client.models = [
        loaded('other/model', [instance('other/model', 4096)]),
      ];

      expect(await backend.contextLength('qwen/qwen3.5-9b'), isNull);
    });

    test('throws when listing models fails', () async {
      client.listModelsError = Exception('offline');

      expect(backend.contextLength('qwen/qwen3.5-9b'), throwsException);
    });

    test('is null when the instance reports no context length', () async {
      client.models = [
        loaded('qwen/qwen3.5-9b', [instance('qwen/qwen3.5-9b', null)]),
      ];

      expect(await backend.contextLength('qwen/qwen3.5-9b'), isNull);
    });
  });

  group('ChatRepositoryImpl selected model with LmStudioChatBackend', () {
    Future<ChatRepositoryImpl> repositoryFor(
      String baseUrl,
      SharedPreferences prefs,
    ) async {
      return ChatRepositoryImpl(
        baseUrl: baseUrl,
        prefs: prefs,
        backend: backend,
      );
    }

    test('isolates the selection by server URL', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final first = await repositoryFor('http://one:1234', prefs);
      final second = await repositoryFor('http://two:1234', prefs);

      await first.selectModel('model-a');

      expect(await first.getSelectedModel(), 'model-a');
      expect(await second.getSelectedModel(), isNull);

      await second.selectModel('model-b');

      expect(await first.getSelectedModel(), 'model-a');
      expect(await second.getSelectedModel(), 'model-b');
    });

    test('writes the per-URL key and not the legacy key', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = await repositoryFor('http://one:1234', prefs);

      await repository.selectModel('model-a');

      expect(prefs.getString('selected_model:http://one:1234'), 'model-a');
      expect(prefs.containsKey('selected_model'), isFalse);
    });

    test('falls back to the legacy key and never rewrites it', () async {
      SharedPreferences.setMockInitialValues({'selected_model': 'old-model'});
      final prefs = await SharedPreferences.getInstance();
      final first = await repositoryFor('http://one:1234', prefs);
      final second = await repositoryFor('http://two:1234', prefs);

      expect(await first.getSelectedModel(), 'old-model');

      await first.selectModel('model-a');

      expect(await first.getSelectedModel(), 'model-a');
      expect(await second.getSelectedModel(), 'old-model');
      expect(prefs.getString('selected_model'), 'old-model');
    });
  });

  group('LmStudioChatBackend stream lifecycle', () {
    late StreamController<LmStudioChatEvent> source;
    var sourceCancelled = false;

    setUp(() {
      sourceCancelled = false;
      source = StreamController<LmStudioChatEvent>(
        onCancel: () => sourceCancelled = true,
      );
      client.eventStream = source.stream;
    });

    Stream<domain.ChatUpdate> send() =>
        backend.sendMessage(message: 'Hi', modelName: 'llama3');

    test('cancel reaches a silent source at once', () async {
      final subscription = send().listen((_) {});
      await Future<void>.delayed(Duration.zero);

      unawaited(subscription.cancel());
      await Future<void>.delayed(Duration.zero);

      expect(sourceCancelled, isTrue);
    });

    test('cancel between events reaches the source at once', () async {
      final updates = <domain.ChatUpdate>[];
      final subscription = send().listen(updates.add);
      source.add(const LmStudioChatEvent(content: 'Hel'));
      await Future<void>.delayed(Duration.zero);

      unawaited(subscription.cancel());
      await Future<void>.delayed(Duration.zero);

      expect(updates.map((update) => update.content), ['Hel']);
      expect(sourceCancelled, isTrue);
    });

    test('pause and resume reach the source', () async {
      final subscription = send().listen((_) {});
      await Future<void>.delayed(Duration.zero);

      subscription.pause();
      expect(source.isPaused, isTrue);

      subscription.resume();
      expect(source.isPaused, isFalse);
      unawaited(subscription.cancel());
    });

    test('an error from the source reaches the listener, then ends', () async {
      final events = <Object>[];
      final finished = Completer<void>();
      send().listen(
        events.add,
        onError: events.add,
        onDone: finished.complete,
      );
      source
        ..addError(StateError('boom'))
        ..add(_finish);
      await source.close();

      await finished.future;

      expect(events.first, isA<StateError>());
    });

    test('ends with a complete update when the source closes', () async {
      final updates = <domain.ChatUpdate>[];
      final finished = Completer<void>();
      send().listen(updates.add, onDone: finished.complete);
      source.add(_finish);
      await source.close();

      await finished.future;

      expect(updates.last.type, domain.ChatUpdateType.complete);
    });
  });
}
