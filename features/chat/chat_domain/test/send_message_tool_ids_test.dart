import 'package:chat_domain/chat_domain.dart';
import 'package:flutter_test/flutter_test.dart';

class _ScriptedRepository implements ChatRepository {
  final List<List<ChatUpdate>> scriptedTurns = [];
  final List<List<Message>> histories = [];

  @override
  Stream<ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<Message> history = const [],
    List<ToolSpec> tools = const [],
    String? systemPrompt,
  }) async* {
    histories.add(List.of(history));
    final turn = histories.length - 1;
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
}

class _FetchTool implements ChatTool {
  @override
  String get name => 'web_fetch';

  @override
  String get description => 'Fetches a page.';

  @override
  Map<String, Object?> get parameters => const {'type': 'object'};

  @override
  Future<({bool success, String content})> execute(
    Map<String, Object?> arguments,
  ) async {
    return (success: true, content: 'fetched page');
  }
}

SendMessageRequest _request() {
  return SendMessageRequest(
    sessionId: 's1',
    message: 'Hi',
    modelName: 'm',
    tools: [_FetchTool()],
  );
}

const _toolCall = ChatUpdate(
  type: ChatUpdateType.tool,
  toolCallId: 'call-1',
  toolName: 'web_fetch',
  toolArguments: '{}',
);

void main() {
  late _ScriptedRepository repository;

  setUp(() {
    repository = _ScriptedRepository();
  });

  group('SendMessage tool turns', () {
    test('sets toolResults with the call id on the tool message', () async {
      repository.scriptedTurns.addAll([
        [_toolCall],
        [const ChatUpdate(type: ChatUpdateType.complete)],
      ]);

      await SendMessage(repository)(_request()).toList();

      final toolTurn = repository.histories[1].last;
      expect(toolTurn.role, Role.tool);
      expect(toolTurn.toolResults, hasLength(1));
      expect(toolTurn.toolResults!.single.toolCallId, 'call-1');
      expect(toolTurn.toolResults!.single.content, 'fetched page');
      expect(toolTurn.toolResults!.single.success, isTrue);
    });

    test('gives each of several tool messages its own call id', () async {
      repository.scriptedTurns.addAll([
        [
          _toolCall,
          const ChatUpdate(
            type: ChatUpdateType.tool,
            toolCallId: 'call-2',
            toolName: 'web_fetch',
            toolArguments: '{}',
          ),
        ],
        [const ChatUpdate(type: ChatUpdateType.complete)],
      ]);

      await SendMessage(repository)(_request()).toList();

      final toolTurns = repository.histories[1]
          .where((turn) => turn.role == Role.tool)
          .toList();
      expect(
        [for (final turn in toolTurns) turn.toolResults!.single.toolCallId],
        ['call-1', 'call-2'],
      );
    });

    test('passes servedBy through on the tool path', () async {
      repository.scriptedTurns.addAll([
        [
          const ChatUpdate(
            type: ChatUpdateType.response,
            thinking: 'hmm',
            servedBy: 'model-a',
          ),
          _toolCall,
        ],
        [
          const ChatUpdate(
            type: ChatUpdateType.response,
            content: 'Done',
            servedBy: 'model-b',
          ),
          const ChatUpdate(type: ChatUpdateType.complete),
        ],
      ]);

      final updates = await SendMessage(repository)(_request()).toList();

      final served = [
        for (final update in updates)
          if (update.type == ChatUpdateType.response) update.servedBy,
      ];
      expect(served, ['model-a', 'model-b']);
    });
  });
}
