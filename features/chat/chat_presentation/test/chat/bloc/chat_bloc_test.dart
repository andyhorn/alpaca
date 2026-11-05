import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_chat_repository.dart';

void main() {
  late FakeChatRepository repository;
  late ChatBloc bloc;

  setUp(() {
    repository = FakeChatRepository(
      models: [testModel('llama3'), testModel('mistral')],
      storedModel: 'mistral',
    );
    bloc = ChatBloc(
      listModels: ListModels(repository),
      sendMessage: SendMessage(repository),
      selectModel: SelectModel(repository),
      getSelectedModel: GetSelectedModel(repository),
    );
    addTearDown(bloc.close);
  });

  Future<void> start() async {
    bloc.add(const ChatStarted());
    await bloc.stream.firstWhere(
      (state) => state.status == ChatConversationStatus.ready,
    );
  }

  group('ChatStarted', () {
    test('loads models and restores the stored selection', () async {
      await start();

      expect(bloc.state.models, hasLength(2));
      expect(bloc.state.selectedModel, 'mistral');
      expect(bloc.state.canSend, isTrue);
    });

    test('falls back to the first model when none is stored', () async {
      repository.storedModel = null;
      await start();

      expect(bloc.state.selectedModel, 'llama3');
    });

    test('ignores a stored model the server no longer reports', () async {
      repository.storedModel = 'removed-model';
      await start();

      expect(bloc.state.selectedModel, 'llama3');
    });

    test('leaves no selection when the server has no models', () async {
      repository.models = [];
      await start();

      expect(bloc.state.hasModels, isFalse);
      expect(bloc.state.selectedModel, isNull);
      expect(bloc.state.canSend, isFalse);
    });

    test('surfaces a load failure as an error state', () async {
      repository.listError = Exception('server offline');
      bloc.add(const ChatStarted());
      await bloc.stream.firstWhere(
        (state) => state.status == ChatConversationStatus.error,
      );

      expect(bloc.state.error, contains('server offline'));
    });
  });

  group('ChatMessageSubmitted', () {
    setUp(start);

    test('streams the response into a single assistant message', () async {
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.status == ChatConversationStatus.sending,
      );
      await bloc.stream.firstWhere(
        (state) =>
            state.status == ChatConversationStatus.ready &&
            state.messages.length == 2,
      );

      expect(bloc.state.messages.first.role, Role.user);
      expect(bloc.state.messages.first.content, 'Hi');
      expect(bloc.state.messages.last.role, Role.assistant);
      expect(bloc.state.messages.last.content, 'Hello there');
    });

    test('sends earlier turns as history on the next message', () async {
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 2 && !state.isSending,
      );

      bloc.add(const ChatMessageSubmitted('Follow-up'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 4 && !state.isSending,
      );

      expect(repository.sendCalls, hasLength(2));
      final history = repository.sendCalls.last.history;
      expect(history, hasLength(2));
      expect(history.first.content, 'Hi');
      expect(history.last.content, 'Hello there');
      expect(repository.sendCalls.last.message, 'Follow-up');
    });

    test('ignores blank messages', () async {
      bloc.add(const ChatMessageSubmitted('   '));
      await Future<void>.delayed(Duration.zero);

      expect(repository.sendCalls, isEmpty);
      expect(bloc.state.messages, isEmpty);
    });

    test('reports a stream failure and keeps partial content', () async {
      repository
        ..chunks = ['Partial']
        ..sendError = Exception('connection lost');
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.status == ChatConversationStatus.error,
      );

      expect(bloc.state.error, contains('connection lost'));
      expect(bloc.state.messages.last.content, 'Partial');
    });

    test('omits empty assistant placeholders from history', () async {
      repository
        ..chunks = []
        ..sendError = Exception('connection lost');
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.status == ChatConversationStatus.error,
      );

      repository.sendError = null;
      bloc.add(const ChatMessageSubmitted('Again'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 3 && !state.isSending,
      );

      expect(
        repository.sendCalls.last.history.map((message) => message.content),
        equals(['Hi']),
      );
      expect(bloc.state.messages.first.content, 'Hi');
    });

    test('folds thinking deltas into the assistant message', () async {
      repository
        ..chunks = ['Answer']
        ..thinkingChunks = ['Let me ', 'think.'];
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 2 && !state.isSending,
      );

      final assistant = bloc.state.messages.last;
      expect(assistant.thinking, 'Let me think.');
      expect(assistant.content, 'Answer');
      expect(bloc.state.status, ChatConversationStatus.ready);
    });

    test('keeps tool-call carriers in history', () async {
      repository.toolUpdates = [
        const ChatUpdate(
          type: ChatUpdateType.tool,
          toolCallId: 'call-1',
          toolName: 'web_fetch',
          toolArguments: '{"url":"https://example.com"}',
          toolResult: 'page text',
          toolSuccess: true,
        ),
      ];
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 3 && !state.isSending,
      );

      bloc.add(const ChatMessageSubmitted('Follow-up'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 6 && !state.isSending,
      );

      final history = repository.sendCalls.last.history;
      expect(
        history.map((message) => message.role),
        equals([Role.user, Role.assistant, Role.tool]),
      );
      expect(history[1].toolCalls?.single.name, 'web_fetch');
      expect(history[2].content, 'page text');
    });

    test('folds an executed tool call into the transcript', () async {
      repository.toolUpdates = [
        const ChatUpdate(
          type: ChatUpdateType.tool,
          toolCallId: 'call-1',
          toolName: 'web_fetch',
          toolArguments: '{"url":"https://example.com"}',
          toolResult: 'page text',
          toolSuccess: true,
        ),
      ];
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 3 && !state.isSending,
      );

      final messages = bloc.state.messages;
      expect(messages[0].role, Role.user);
      expect(messages[1].role, Role.assistant);
      expect(messages[1].content, 'Hello there');
      expect(messages[1].toolCalls, hasLength(1));
      expect(messages[1].toolCalls!.single.name, 'web_fetch');
      expect(messages[2].role, Role.tool);
      expect(messages[2].content, 'page text');
      expect(messages[2].toolResults!.single.success, isTrue);
      expect(bloc.state.status, ChatConversationStatus.ready);
    });

    test('attaches a call to the empty assistant placeholder', () async {
      repository
        ..chunks = []
        ..toolUpdates = [
          const ChatUpdate(
            type: ChatUpdateType.tool,
            toolCallId: 'call-1',
            toolName: 'web_fetch',
            toolArguments: '{}',
            toolResult: 'page text',
            toolSuccess: false,
          ),
        ];
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 3 && !state.isSending,
      );

      final messages = bloc.state.messages;
      expect(messages[0].role, Role.user);
      expect(messages[1].toolCalls?.single.arguments, '{}');
      expect(messages[2].toolResults!.single.success, isFalse);
    });

    test('ignores tool updates without a call id or name', () async {
      repository
        ..chunks = []
        ..toolUpdates = [
          const ChatUpdate(type: ChatUpdateType.tool, toolResult: 'orphan'),
        ];
      bloc.add(const ChatMessageSubmitted('Hi'));
      await Future<void>.delayed(Duration.zero);

      // Only the user message and assistant placeholder remain.
      expect(bloc.state.messages, hasLength(2));
    });
  });

  group('ChatModelSelected', () {
    test('updates and persists the selection', () async {
      await start();

      bloc.add(const ChatModelSelected('llama3'));
      await bloc.stream.firstWhere((state) => state.selectedModel == 'llama3');

      expect(repository.storedModel, 'llama3');
    });
  });

  group('ChatCleared', () {
    test('empties the conversation without touching the selection', () async {
      await start();
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 2 && !state.isSending,
      );

      bloc.add(const ChatCleared());
      await bloc.stream.firstWhere((state) => state.messages.isEmpty);

      expect(bloc.state.selectedModel, 'mistral');
      expect(bloc.state.error, isNull);
    });
  });

  group('ChatErrorDismissed', () {
    test('clears the error and returns to ready', () async {
      repository.listError = Exception('server offline');
      bloc.add(const ChatStarted());
      await bloc.stream.firstWhere(
        (state) => state.status == ChatConversationStatus.error,
      );

      bloc.add(const ChatErrorDismissed());
      await bloc.stream.firstWhere((state) => state.error == null);

      expect(bloc.state.status, ChatConversationStatus.ready);
    });
  });
}
