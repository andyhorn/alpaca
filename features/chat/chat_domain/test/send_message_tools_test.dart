import 'package:chat_domain/chat_domain.dart';
import 'package:flutter_test/flutter_test.dart';

/// A repository that plays one scripted update list per `sendMessage` call.
class _ScriptedRepository implements ChatRepository {
  final List<List<ChatUpdate>> scriptedTurns = [];
  final List<_Call> calls = [];

  @override
  Stream<ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<Message> history = const [],
    List<ToolSpec> tools = const [],
    String? systemPrompt,
  }) async* {
    calls.add(
      _Call(
        message: message,
        modelName: modelName,
        history: List.of(history),
        tools: List.of(tools),
        systemPrompt: systemPrompt,
      ),
    );
    final turn = calls.length - 1;
    if (turn < scriptedTurns.length) {
      yield* Stream.fromIterable(scriptedTurns[turn]);
    }
  }

  @override
  Future<List<OllamaModel>> listModels() async => [];

  @override
  Future<List<ChatSession>> getChatHistory() async => [];

  @override
  Future<ChatSession?> getChatSession(String sessionId) async => null;

  @override
  Future<void> saveChatSession(ChatSession session) async {}

  @override
  Future<void> deleteChatSession(String sessionId) async {}

  @override
  Future<void> clearChatHistory() async {}

  @override
  Future<void> selectModel(String modelName) async {}

  @override
  Future<String?> getSelectedModel() async => null;

  @override
  Future<int?> contextLength(String modelName) async => null;
}

class _Call {
  _Call({
    required this.message,
    required this.modelName,
    required this.history,
    required this.tools,
    this.systemPrompt,
  });

  final String message;
  final String modelName;
  final List<Message> history;
  final List<ToolSpec> tools;
  final String? systemPrompt;
}

/// A [ChatTool] that records its arguments and returns a fixed outcome.
class _RecordingTool implements ChatTool {
  _RecordingTool({this.outcome = _fetched, this.error});

  static const _fetched = (success: true, content: 'fetched page');

  final ({bool success, String content}) outcome;
  final Object? error;
  final List<Map<String, Object?>> executedArguments = [];

  @override
  String get name => 'web_fetch';

  @override
  String get description => 'Fetches a page.';

  @override
  Map<String, Object?> get parameters => const {
    'type': 'object',
    'properties': {
      'url': {'type': 'string'},
    },
  };

  @override
  Future<({bool success, String content})> execute(
    Map<String, Object?> arguments,
  ) async {
    executedArguments.add(arguments);
    if (error case final error?) throw error;
    return outcome;
  }
}

ChatUpdate _toolCallUpdate(String name, String arguments) {
  return ChatUpdate(
    type: ChatUpdateType.tool,
    toolCallId: 'call-1',
    toolName: name,
    toolArguments: arguments,
  );
}

void main() {
  late _ScriptedRepository repository;
  late _RecordingTool tool;

  setUp(() {
    repository = _ScriptedRepository();
    tool = _RecordingTool();
  });

  SendMessageRequest request({
    List<ChatTool> tools = const [],
    String? systemPrompt,
  }) {
    return SendMessageRequest(
      sessionId: 's1',
      message: 'Hi',
      modelName: 'llama3',
      tools: tools,
      systemPrompt: systemPrompt,
    );
  }

  group('SendMessage without tools', () {
    test('forwards the system prompt', () async {
      repository.scriptedTurns.add([
        const ChatUpdate(type: ChatUpdateType.complete),
      ]);

      await SendMessage(repository)
          .call(request(systemPrompt: 'Be brief.'))
          .toList();

      expect(repository.calls.single.systemPrompt, 'Be brief.');
    });

    test(
      'is a single repository round-trip with no tools advertised',
      () async {
        repository.scriptedTurns.add([
          const ChatUpdate(type: ChatUpdateType.response, content: 'Hey'),
          const ChatUpdate(type: ChatUpdateType.complete),
        ]);

        final updates = await SendMessage(repository).call(request()).toList();

        expect(repository.calls, hasLength(1));
        expect(repository.calls.single.message, equals('Hi'));
        expect(repository.calls.single.tools, isEmpty);
        expect(
          updates.map((update) => update.type),
          equals([ChatUpdateType.response, ChatUpdateType.complete]),
        );
      },
    );
  });

  group('SendMessage usage', () {
    const usage = TokenUsage(promptTokens: 12, completionTokens: 34);

    test('forwards usage on the complete update without tools', () async {
      repository.scriptedTurns.add([
        const ChatUpdate(type: ChatUpdateType.response, content: 'Hey'),
        const ChatUpdate(type: ChatUpdateType.complete, usage: usage),
      ]);

      final updates = await SendMessage(repository).call(request()).toList();

      expect(updates.last.isComplete, isTrue);
      expect(updates.last.usage, same(usage));
    });

    test('final complete carries the last round usage with tools', () async {
      const firstRound = TokenUsage(promptTokens: 5, completionTokens: 6);
      repository.scriptedTurns.addAll([
        [
          _toolCallUpdate('web_fetch', '{"url":"https://example.com"}'),
          const ChatUpdate(type: ChatUpdateType.complete, usage: firstRound),
        ],
        [
          const ChatUpdate(type: ChatUpdateType.response, content: 'Done'),
          const ChatUpdate(type: ChatUpdateType.complete, usage: usage),
        ],
      ]);

      final updates = await SendMessage(repository)
          .call(request(tools: [tool]))
          .toList();

      final completes = updates.where((update) => update.isComplete).toList();
      expect(completes, hasLength(1));
      expect(completes.single.usage, same(usage));
    });

    test('final complete sums the usage of every round with tools', () async {
      const firstRound = TokenUsage(promptTokens: 5, completionTokens: 6);
      repository.scriptedTurns.addAll([
        [
          _toolCallUpdate('web_fetch', '{"url":"https://example.com"}'),
          const ChatUpdate(type: ChatUpdateType.complete, usage: firstRound),
        ],
        [
          const ChatUpdate(type: ChatUpdateType.response, content: 'Done'),
          const ChatUpdate(type: ChatUpdateType.complete, usage: usage),
        ],
      ]);

      final updates = await SendMessage(repository)
          .call(request(tools: [tool]))
          .toList();

      final complete = updates.singleWhere((update) => update.isComplete);
      expect(complete.usage, same(usage));
      expect(complete.totalUsage?.promptTokens, equals(17));
      expect(complete.totalUsage?.completionTokens, equals(40));
    });

    test('final complete has no total for a single round with tools', () async {
      repository.scriptedTurns.add([
        const ChatUpdate(type: ChatUpdateType.response, content: 'Done'),
        const ChatUpdate(type: ChatUpdateType.complete, usage: usage),
      ]);

      final updates = await SendMessage(repository)
          .call(request(tools: [tool]))
          .toList();

      final complete = updates.singleWhere((update) => update.isComplete);
      expect(complete.usage, same(usage));
      expect(complete.totalUsage, isNull);
    });

    test('final complete sums rounds that left counts out', () async {
      repository.scriptedTurns.addAll([
        [
          _toolCallUpdate('web_fetch', '{"url":"https://example.com"}'),
          const ChatUpdate(
            type: ChatUpdateType.complete,
            usage: TokenUsage(promptTokens: 5),
          ),
        ],
        [
          const ChatUpdate(type: ChatUpdateType.response, content: 'Done'),
          const ChatUpdate(
            type: ChatUpdateType.complete,
            usage: TokenUsage(promptTokens: 7),
          ),
        ],
      ]);

      final updates = await SendMessage(repository)
          .call(request(tools: [tool]))
          .toList();

      final complete = updates.singleWhere((update) => update.isComplete);
      expect(complete.totalUsage?.promptTokens, equals(12));
      expect(complete.totalUsage?.completionTokens, isNull);
    });

    test(
      'keeps earlier rounds in the total when the last reports none',
      () async {
        repository.scriptedTurns.addAll([
          [
            _toolCallUpdate('web_fetch', '{"url":"https://example.com"}'),
            const ChatUpdate(type: ChatUpdateType.complete, usage: usage),
          ],
          [
            const ChatUpdate(type: ChatUpdateType.response, content: 'Done'),
            const ChatUpdate(type: ChatUpdateType.complete),
          ],
        ]);

        final updates = await SendMessage(repository)
            .call(request(tools: [tool]))
            .toList();

        expect(updates.last.isComplete, isTrue);
        expect(updates.last.usage, isNull);
        expect(updates.last.totalUsage?.promptTokens, equals(12));
        expect(updates.last.totalUsage?.completionTokens, equals(34));
      },
    );

    test('keeps the only reported round in the total of three', () async {
      repository.scriptedTurns.addAll([
        [
          _toolCallUpdate('web_fetch', '{"url":"https://example.com"}'),
          const ChatUpdate(type: ChatUpdateType.complete, usage: usage),
        ],
        [
          _toolCallUpdate('web_fetch', '{"url":"https://example.org"}'),
          const ChatUpdate(type: ChatUpdateType.complete),
        ],
        [
          const ChatUpdate(type: ChatUpdateType.response, content: 'Done'),
          const ChatUpdate(type: ChatUpdateType.complete),
        ],
      ]);

      final updates = await SendMessage(repository)
          .call(request(tools: [tool]))
          .toList();

      expect(updates.last.usage, isNull);
      expect(updates.last.totalUsage?.promptTokens, equals(12));
      expect(updates.last.totalUsage?.completionTokens, equals(34));
    });

    test('has no total when no round reported usage', () async {
      repository.scriptedTurns.addAll([
        [
          _toolCallUpdate('web_fetch', '{"url":"https://example.com"}'),
          const ChatUpdate(type: ChatUpdateType.complete),
        ],
        [
          const ChatUpdate(type: ChatUpdateType.response, content: 'Done'),
          const ChatUpdate(type: ChatUpdateType.complete),
        ],
      ]);

      final updates = await SendMessage(repository)
          .call(request(tools: [tool]))
          .toList();

      expect(updates.last.usage, isNull);
      expect(updates.last.totalUsage, isNull);
    });
  });

  group('SendMessage tool loop', () {
    test('forwards the system prompt on every round', () async {
      repository.scriptedTurns.addAll([
        [_toolCallUpdate('web_fetch', '{"url":"https://example.com"}')],
        [
          const ChatUpdate(type: ChatUpdateType.response, content: 'Done'),
          const ChatUpdate(type: ChatUpdateType.complete),
        ],
      ]);

      await SendMessage(repository)
          .call(request(tools: [tool], systemPrompt: 'Be brief.'))
          .toList();

      expect(repository.calls, hasLength(2));
      expect(
        repository.calls.map((call) => call.systemPrompt),
        everyElement('Be brief.'),
      );
    });

    test(
      'executes the tool and feeds the result back for a final answer',
      () async {
        repository.scriptedTurns.addAll([
          [_toolCallUpdate('web_fetch', '{"url":"https://example.com"}')],
          [
            const ChatUpdate(type: ChatUpdateType.response, content: 'Done'),
            const ChatUpdate(type: ChatUpdateType.complete),
          ],
        ]);

        final updates = await SendMessage(repository)
            .call(request(tools: [tool]))
            .toList();

        expect(tool.executedArguments, [
          {'url': 'https://example.com'},
        ]);
        expect(updates, hasLength(3));
        expect(updates[0].type, equals(ChatUpdateType.tool));
        expect(updates[0].toolCallId, equals('call-1'));
        expect(updates[0].toolName, equals('web_fetch'));
        expect(updates[0].toolResult, equals('fetched page'));
        expect(updates[0].toolSuccess, isTrue);
        expect(updates[1].content, equals('Done'));
        expect(updates[2].isComplete, isTrue);

        // Second turn continues from the transcript with no new user message.
        expect(repository.calls, hasLength(2));
        expect(repository.calls[1].message, isEmpty);
        expect(repository.calls[1].tools.single.name, equals('web_fetch'));
        final replayed = repository.calls[1].history;
        expect(replayed, hasLength(3));
        expect(replayed[0].role, equals(Role.user));
        expect(replayed[0].content, equals('Hi'));
        expect(replayed[1].role, equals(Role.assistant));
        expect(replayed[1].toolCalls?.single.name, equals('web_fetch'));
        expect(replayed[2].role, equals(Role.tool));
        expect(replayed[2].content, equals('fetched page'));
      },
    );

    test('feeds a failed tool result back to the model', () async {
      final failingTool = _RecordingTool(
        outcome: (success: false, content: 'The server responded with 404.'),
      );
      repository.scriptedTurns.addAll([
        [_toolCallUpdate('web_fetch', '{"url":"https://example.com"}')],
        [
          const ChatUpdate(type: ChatUpdateType.response, content: 'Sorry'),
          const ChatUpdate(type: ChatUpdateType.complete),
        ],
      ]);

      final updates = await SendMessage(repository)
          .call(request(tools: [failingTool]))
          .toList();

      final toolUpdate = updates.first;
      expect(toolUpdate.toolSuccess, isFalse);
      expect(toolUpdate.toolResult, equals('The server responded with 404.'));
      expect(
        repository.calls[1].history.last.content,
        equals('The server responded with 404.'),
      );
    });

    test('reports a thrown tool error as a failed tool result', () async {
      final throwingTool = _RecordingTool(error: StateError('boom'));
      repository.scriptedTurns.addAll([
        [_toolCallUpdate('web_fetch', '{}')],
        [const ChatUpdate(type: ChatUpdateType.complete)],
      ]);

      final updates = await SendMessage(repository)
          .call(request(tools: [throwingTool]))
          .toList();

      expect(updates.first.toolResult, contains('The tool failed'));
      expect(updates.first.toolSuccess, isFalse);
      expect(updates.last.isComplete, isTrue);
    });

    test('feeds an unknown tool back to the model', () async {
      repository.scriptedTurns.addAll([
        [_toolCallUpdate('calculator', '{"x":1}')],
        [const ChatUpdate(type: ChatUpdateType.complete)],
      ]);

      final updates = await SendMessage(repository)
          .call(request(tools: [tool]))
          .toList();

      expect(tool.executedArguments, isEmpty);
      expect(updates.first.toolResult, equals('Unknown tool: calculator'));
    });

    test('feeds invalid JSON arguments back to the model', () async {
      repository.scriptedTurns.addAll([
        [_toolCallUpdate('web_fetch', 'not json')],
        [const ChatUpdate(type: ChatUpdateType.complete)],
      ]);

      final updates = await SendMessage(repository)
          .call(request(tools: [tool]))
          .toList();

      expect(tool.executedArguments, isEmpty);
      expect(updates.first.toolResult, contains('not valid JSON'));
    });

    test('stops after the round bound with a readable error', () async {
      for (var round = 0; round < SendMessage.maxToolRounds; round++) {
        repository.scriptedTurns.add([
          _toolCallUpdate('web_fetch', '{"url":"https://example.com"}'),
        ]);
      }

      final updates = await SendMessage(repository)
          .call(request(tools: [tool]))
          .toList();

      expect(repository.calls, hasLength(SendMessage.maxToolRounds));
      expect(tool.executedArguments, hasLength(SendMessage.maxToolRounds));
      final last = updates.last;
      expect(last.isError, isTrue);
      expect(last.error, contains('${SendMessage.maxToolRounds} tool rounds'));
    });

    test('keeps streamed text issued before the tool call', () async {
      repository.scriptedTurns.addAll([
        [
          const ChatUpdate(type: ChatUpdateType.response, content: 'Looking'),
          _toolCallUpdate('web_fetch', '{"url":"https://example.com"}'),
        ],
        [const ChatUpdate(type: ChatUpdateType.complete)],
      ]);

      await SendMessage(repository).call(request(tools: [tool])).toList();

      final assistantTurn = repository.calls[1].history[1];
      expect(assistantTurn.role, equals(Role.assistant));
      expect(assistantTurn.content, equals('Looking'));
      expect(assistantTurn.toolCalls, isNotNull);
    });
  });
}
