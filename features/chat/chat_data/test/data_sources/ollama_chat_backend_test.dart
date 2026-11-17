import 'dart:async';

import 'package:chat_data/src/data_sources/ollama_chat_backend.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:ollama_client/ollama_client.dart';

class _FakeOllamaClient extends OllamaClient {
  _FakeOllamaClient() : super(Uri.parse('http://localhost'));

  List<OllamaModelDto> models = [];
  List<RunningModelDto> running = [];
  Object? psError;
  List<ChatChunkDto> chunks = [];
  Stream<ChatChunkDto>? chunkStream;
  List<ChatMessageDto>? lastMessages;
  List<ToolDto>? lastTools;
  String? lastModel;

  @override
  Future<List<OllamaModelDto>> listModels() async => models;

  @override
  Future<List<RunningModelDto>> ps() async {
    if (psError case final error?) throw error;
    return running;
  }

  @override
  Stream<ChatChunkDto> chat({
    required String model,
    required List<ChatMessageDto> messages,
    List<ToolDto>? tools,
  }) {
    lastModel = model;
    lastMessages = messages;
    lastTools = tools;
    return chunkStream ?? Stream.fromIterable(chunks);
  }
}

ChatChunkDto _toolChunk(Object? arguments, {String? id}) {
  return ChatChunkDto(
    model: 'm',
    message: ChatMessageDto(
      role: 'assistant',
      toolCalls: [
        ToolCallDto(
          id: id,
          function: FunctionCallDto(name: 'web_fetch', arguments: arguments),
        ),
      ],
    ),
    done: false,
  );
}

const _done = ChatChunkDto(model: 'm', done: true);

void main() {
  late _FakeOllamaClient client;
  late OllamaChatBackend backend;

  setUp(() {
    client = _FakeOllamaClient();
    backend = OllamaChatBackend(client);
  });

  Future<List<domain.ChatUpdate>> send({
    String message = 'Hi',
    List<domain.Message> history = const [],
    List<domain.ToolSpec> tools = const [],
    String? systemPrompt,
  }) {
    return backend
        .sendMessage(
          message: message,
          modelName: 'm',
          history: history,
          tools: tools,
          systemPrompt: systemPrompt,
        )
        .toList();
  }

  group('listModels', () {
    test('maps the api models to domain models', () async {
      client.models = [
        OllamaModelDto(
          name: 'llama3',
          model: 'llama3:latest',
          modifiedAt: DateTime.utc(2026, 1, 1),
          size: 10,
          digest: 'abc',
        ),
      ];

      final models = await backend.listModels();

      expect(models.single.name, 'llama3');
      expect(models.single.model, 'llama3:latest');
    });
  });

  group('sendMessage', () {
    test('sends the model, system prompt, history and user turn', () async {
      client.chunks = [_done];

      await send(
        systemPrompt: 'Be brief.',
        history: [domain.Message(role: .user, content: 'earlier')],
      );

      expect(client.lastModel, 'm');
      final messages = client.lastMessages!;
      expect(messages.map((m) => m.role), ['system', 'user', 'user']);
      expect(messages.map((m) => m.content), ['Be brief.', 'earlier', 'Hi']);
    });

    test('never replays usage from the history', () async {
      client.chunks = [_done];

      await send(
        history: [
          domain.Message(
            role: .assistant,
            content: 'earlier',
            usage: const domain.TokenUsage(
              promptTokens: 1,
              completionTokens: 2,
            ),
          ),
        ],
      );

      final json = client.lastMessages!.first.toJson();
      expect(json.containsKey('usage'), isFalse);
      expect(json.keys, everyElement(isNot(contains('token'))));
    });

    test('never replays the stopped flag from the history', () async {
      client.chunks = [_done];

      await send(
        history: [
          domain.Message(role: .assistant, content: 'Cut', stopped: true),
        ],
      );

      final json = client.lastMessages!.first.toJson();
      expect(json.containsKey('stopped'), isFalse);
      expect(client.lastMessages!.first.content, 'Cut');
    });

    test('sends no system message for a blank prompt', () async {
      client.chunks = [_done];

      await send(systemPrompt: '  ');

      expect(client.lastMessages!.map((m) => m.role), ['user']);
    });

    test('sends no user turn for an empty message', () async {
      client.chunks = [_done];

      await send(message: '');

      expect(client.lastMessages, isEmpty);
    });

    test('yields a response update and then complete', () async {
      client.chunks = [
        const ChatChunkDto(
          model: 'm',
          message: ChatMessageDto(role: 'assistant', content: 'Hello'),
          done: false,
        ),
        _done,
      ];

      final updates = await send();

      expect(updates.first.type, domain.ChatUpdateType.response);
      expect(updates.first.content, 'Hello');
      expect(updates.last.type, domain.ChatUpdateType.complete);
      expect(updates.last.done, isTrue);
    });

    test('yields thinking, and partial for a non-assistant role', () async {
      client.chunks = [
        const ChatChunkDto(
          model: 'm',
          message: ChatMessageDto(role: 'assistant', thinking: 'hmm'),
          done: false,
        ),
        const ChatChunkDto(
          model: 'm',
          message: ChatMessageDto(role: 'user', content: 'x'),
          done: false,
        ),
        _done,
      ];

      final updates = await send();

      expect(updates[0].thinking, 'hmm');
      expect(updates[0].type, domain.ChatUpdateType.response);
      expect(updates[1].type, domain.ChatUpdateType.partial);
    });

    test('puts the token counts of the done chunk on complete', () async {
      client.chunks = [
        const ChatChunkDto(
          model: 'm',
          done: true,
          promptEvalCount: 26,
          evalCount: 298,
        ),
      ];

      final updates = await send();

      expect(updates.single.usage?.promptTokens, 26);
      expect(updates.single.usage?.completionTokens, 298);
    });

    test('keeps one count when the server omits the other', () async {
      client.chunks = [
        const ChatChunkDto(model: 'm', done: true, evalCount: 40),
      ];

      final updates = await send();

      expect(updates.single.usage?.promptTokens, isNull);
      expect(updates.single.usage?.completionTokens, 40);
    });

    test('leaves usage null when the server reports no counts', () async {
      client.chunks = [_done];

      final updates = await send();

      expect(updates.single.usage, isNull);
    });

    test('stops reading after the done chunk', () async {
      client.chunks = [
        _done,
        const ChatChunkDto(
          model: 'm',
          message: ChatMessageDto(role: 'assistant', content: 'late'),
          done: false,
        ),
      ];

      final updates = await send();

      expect(updates.single.type, domain.ChatUpdateType.complete);
    });
  });

  group('tool calls from the server', () {
    test('keep string arguments as they are', () async {
      client.chunks = [_toolChunk('{"url":"https://a"}', id: 'c1'), _done];

      final updates = await send();

      expect(updates.first.type, domain.ChatUpdateType.tool);
      expect(updates.first.toolCallId, 'c1');
      expect(updates.first.toolName, 'web_fetch');
      expect(updates.first.toolArguments, '{"url":"https://a"}');
    });

    test('encode object arguments as a JSON string', () async {
      client.chunks = [
        _toolChunk({'url': 'https://a'}, id: 'c1'),
        _done,
      ];

      final updates = await send();

      expect(updates.first.toolArguments, '{"url":"https://a"}');
    });

    test('fall back to toString for arguments JSON cannot encode', () async {
      final unencodable = Object();
      client.chunks = [_toolChunk(unencodable, id: 'c1'), _done];

      final updates = await send();

      expect(updates.first.toolArguments, '$unencodable');
    });

    test('get a synthesized id when the server sends none', () async {
      client.chunks = [_toolChunk('{}'), _toolChunk('{}'), _done];

      final updates = await send();

      final ids = [updates[0].toolCallId, updates[1].toolCallId];
      expect(ids, everyElement(isNotEmpty));
      expect(ids[0], isNot(ids[1]));
    });
  });

  group('tool calls sent to the server', () {
    Future<List<ToolCallDto>> sentCalls(String arguments) async {
      client.chunks = [_done];
      final history = [
        domain.Message(
          role: .assistant,
          content: '',
          toolCalls: [
            domain.ToolCall(id: 'c1', name: 'web_fetch', arguments: arguments),
          ],
        ),
      ];
      await send(message: '', history: history);
      return client.lastMessages!.single.toolCalls!;
    }

    test('decode JSON arguments into an object', () async {
      final calls = await sentCalls('{"url":"https://a"}');

      expect(calls.single.id, 'c1');
      expect(calls.single.type, 'function');
      expect(calls.single.function.arguments, {'url': 'https://a'});
    });

    test('keep malformed JSON arguments as the raw string', () async {
      final calls = await sentCalls('{"url":');

      expect(calls.single.function.arguments, '{"url":');
    });

    test('send null content for an assistant turn with no text', () async {
      await sentCalls('{}');

      expect(client.lastMessages!.single.content, isNull);
    });

    test('keep the text of an assistant turn that has some', () async {
      client.chunks = [_done];
      final history = [
        domain.Message(
          role: .assistant,
          content: 'Let me look.',
          toolCalls: [domain.ToolCall(name: 'web_fetch', arguments: '{}')],
        ),
      ];

      await send(message: '', history: history);

      expect(client.lastMessages!.single.content, 'Let me look.');
    });

    test('send a tool turn as role and content only', () async {
      client.chunks = [_done];
      final history = [
        domain.Message(
          role: .tool,
          content: 'page',
          toolResults: const [
            domain.ToolResult(toolCallId: 'c1', content: 'page'),
          ],
        ),
      ];

      await send(message: '', history: history);

      final sent = client.lastMessages!.single;
      expect(sent.role, 'tool');
      expect(sent.content, 'page');
      expect(sent.toolCalls, isNull);
    });
  });

  group('tool specs', () {
    test('advertise none for a plain call', () async {
      client.chunks = [_done];

      await send();

      expect(client.lastTools, isNull);
    });

    test('pass the name, description and parameters', () async {
      client.chunks = [_done];

      await send(
        tools: const [
          domain.ToolSpec(
            name: 'web_fetch',
            description: 'Fetch a page',
            parameters: {'type': 'object'},
          ),
        ],
      );

      final function = client.lastTools!.single.function;
      expect(function.name, 'web_fetch');
      expect(function.description, 'Fetch a page');
      expect(function.parameters, {'type': 'object'});
    });

    test('send null parameters when the spec has none', () async {
      client.chunks = [_done];

      await send(
        tools: const [domain.ToolSpec(name: 'ping', description: 'Ping')],
      );

      expect(client.lastTools!.single.function.parameters, isNull);
    });
  });

  group('contextLength', () {
    test('returns the context length of the loaded model', () async {
      client.running = [
        const RunningModelDto(
          name: 'llama3:latest',
          model: 'llama3:latest',
          contextLength: 4096,
        ),
      ];

      expect(await backend.contextLength('llama3:latest'), 4096);
    });

    test('matches on the model field as well as the name', () async {
      client.running = [
        const RunningModelDto(
          name: 'alias',
          model: 'llama3:latest',
          contextLength: 8192,
        ),
      ];

      expect(await backend.contextLength('llama3:latest'), 8192);
    });

    test('is null when the model is not loaded', () async {
      client.running = [
        const RunningModelDto(
          name: 'other:latest',
          model: 'other:latest',
          contextLength: 4096,
        ),
      ];

      expect(await backend.contextLength('llama3:latest'), isNull);
    });

    test('is null when the server does not report the length', () async {
      client.running = [
        const RunningModelDto(name: 'llama3:latest', model: 'llama3:latest'),
      ];

      expect(await backend.contextLength('llama3:latest'), isNull);
    });

    test('throws when listing running models fails', () async {
      client.psError = Exception('offline');

      expect(backend.contextLength('llama3:latest'), throwsException);
    });

    test('is null when nothing is loaded', () async {
      expect(await backend.contextLength('llama3:latest'), isNull);
    });
  });

  group('OllamaChatBackend stream lifecycle', () {
    late StreamController<ChatChunkDto> source;
    var sourceCancelled = false;

    setUp(() {
      sourceCancelled = false;
      source = StreamController<ChatChunkDto>(
        onCancel: () => sourceCancelled = true,
      );
      client.chunkStream = source.stream;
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

    test('cancel between chunks reaches the source at once', () async {
      final updates = <domain.ChatUpdate>[];
      final subscription = send().listen(updates.add);
      source.add(
        const ChatChunkDto(
          model: 'm',
          message: ChatMessageDto(role: 'assistant', content: 'Hel'),
          done: false,
        ),
      );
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
        ..add(_done);

      await finished.future;

      expect(events.first, isA<StateError>());
    });

    test('ends with a complete update and stops reading after done', () async {
      final updates = <domain.ChatUpdate>[];
      final finished = Completer<void>();
      send().listen(updates.add, onDone: finished.complete);
      source.add(_done);

      await finished.future;

      expect(updates.map((update) => update.type), [
        domain.ChatUpdateType.complete,
      ]);
      expect(sourceCancelled, isTrue);
    });
  });
}
