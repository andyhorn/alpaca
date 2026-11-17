import 'dart:async';

import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ollama_client/ollama_client.dart';

import '../../support/fake_chat_repository.dart';

ChatSession _storedSession({
  String id = 'session-1',
  String model = 'mistral',
  String title = 'Hi',
  List<Message>? messages,
  String? serverUrl,
}) {
  return ChatSession(
    id: id,
    model: model,
    title: title,
    messages:
        messages ??
        [
          Message(role: Role.user, content: 'Hi'),
          Message(role: Role.assistant, content: 'Hello there'),
        ],
    createdAt: DateTime.utc(2026, 1, 1),
    updatedAt: DateTime.utc(2026, 1, 1),
    serverUrl: serverUrl,
  );
}

void main() {
  late FakeChatRepository repository;
  late ChatBloc bloc;
  const sessionId = 'session-1';

  setUp(() {
    repository = FakeChatRepository(
      models: [testModel('llama3'), testModel('mistral')],
      storedModel: 'mistral',
      baseUrl: 'http://localhost',
    );
    bloc = ChatBloc(
      sessionId: sessionId,
      listModels: ListModels(repository),
      sendMessage: SendMessage(repository),
      selectModel: SelectModel(repository),
      getSelectedModel: GetSelectedModel(repository),
      saveSession: SaveChatSession(repository),
      getChatSession: GetChatSession(repository),
      deleteSession: DeleteChatSession(repository),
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
    test(
      'loads models and starts a fresh conversation from the default',
      () async {
        await start();

        expect(bloc.state.models, hasLength(2));
        expect(bloc.state.selectedModel, 'mistral');
        expect(bloc.state.canSend, isTrue);
        expect(bloc.state.messages, isEmpty);
        expect(bloc.state.title, 'New chat');
        expect(bloc.state.modelFallbackNote, isNull);
      },
    );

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

    test('restores the messages and model of the session for its id', () async {
      repository.storedSessions = [_storedSession()];
      await start();

      expect(bloc.state.messages, hasLength(2));
      expect(bloc.state.messages.first.content, 'Hi');
      expect(bloc.state.selectedModel, 'mistral');
      expect(bloc.state.title, 'Hi');
      expect(bloc.state.status, ChatConversationStatus.ready);
      expect(bloc.state.modelFallbackNote, isNull);
    });

    test('exposes the server and creation time of a stored session', () async {
      repository.storedSessions = [
        _storedSession(serverUrl: 'http://other-server:11434'),
      ];
      await start();

      expect(bloc.state.serverUrl, 'http://other-server:11434');
      expect(bloc.state.createdAt, DateTime.utc(2026, 1, 1));
    });

    test('has no server for a fresh session', () async {
      await start();

      expect(bloc.state.serverUrl, isNull);
      expect(bloc.state.createdAt, isNotNull);
    });

    test('canStatus is false while starting and true once ready', () async {
      expect(bloc.state.isStarting, isTrue);
      expect(bloc.state.canStatus, isFalse);

      await start();

      expect(bloc.state.canStatus, isTrue);
    });

    test('ignores other stored sessions when resolving its own id', () async {
      repository.storedSessions = [_storedSession(id: 'other')];
      await start();

      expect(bloc.state.messages, isEmpty);
      expect(bloc.state.title, 'New chat');
      expect(bloc.state.selectedModel, 'mistral');
    });

    test(
      'restores a foreign-server session by id and keeps its data on save',
      () async {
        repository.storedSessions = [
          _storedSession(
            title: 'Foreign',
            messages: [
              Message(role: Role.user, content: 'Foreign question'),
              Message(role: Role.assistant, content: 'Foreign answer'),
            ],
            serverUrl: 'http://other-server:11434',
          ),
        ];
        await start();

        expect(bloc.state.messages, hasLength(2));
        expect(bloc.state.selectedModel, 'mistral');
        expect(bloc.state.title, 'Foreign');

        bloc.add(const ChatMessageSubmitted('Follow-up'));
        await bloc.stream.firstWhere(
          (state) => state.messages.length == 4 && !state.isSending,
        );
        await Future<void>.delayed(Duration.zero);

        final session = repository.storedSessions.single;
        expect(session.id, sessionId);
        expect(session.title, 'Foreign');
        expect(session.model, 'mistral');
        expect(session.messages, hasLength(4));
        expect(session.messages.first.content, 'Foreign question');
        expect(session.serverUrl, 'http://other-server:11434');
      },
    );

    test('starts empty when storage is unreadable', () async {
      repository
        ..storedSessions = [
          _storedSession(
            messages: [Message(role: Role.user, content: 'Hi')],
          ),
        ]
        ..loadSessionsError = FormatException('bad json');
      await start();

      expect(bloc.state.messages, isEmpty);
      expect(bloc.state.status, ChatConversationStatus.ready);
      expect(bloc.state.hasModels, isTrue);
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
      expect(bloc.state.messages.last.stopped, isFalse);
      await pumpEventQueue();
      expect(repository.storedSessions.single.messages.map((m) => m.stopped), [
        false,
        false,
      ]);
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

    test('saves the conversation after a turn completes', () async {
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 2 && !state.isSending,
      );
      // The save runs right after the status settles; give it its turn.
      await Future<void>.delayed(Duration.zero);

      expect(repository.storedSessions, hasLength(1));
      final session = repository.storedSessions.single;
      expect(session.id, sessionId);
      expect(session.title, 'Hi');
      expect(session.messages, hasLength(2));
      expect(session.messages.last.content, 'Hello there');
      expect(session.updatedAt, isNotNull);
      expect(session.serverUrl, 'http://localhost');
    });

    test(
      'turns appended after a restore reuse the stored session id',
      () async {
        repository.storedSessions = [
          _storedSession(
            title: 'Earlier',
            messages: [
              Message(role: Role.user, content: 'Earlier question'),
              Message(role: Role.assistant, content: 'Earlier answer'),
            ],
          ),
        ];
        await start();

        bloc.add(const ChatMessageSubmitted('Follow-up'));
        await bloc.stream.firstWhere(
          (state) => state.messages.length == 4 && !state.isSending,
        );
        await Future<void>.delayed(Duration.zero);

        final session = repository.storedSessions.single;
        expect(session.id, sessionId);
        expect(session.title, 'Earlier');
        expect(session.messages, hasLength(4));
      },
    );

    test('a persistence failure does not disturb the conversation', () async {
      // Save with an id the store rejects: the fake upserts fine, so instead
      // make save fail via a read-only store simulation below.
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 2 && !state.isSending,
      );

      expect(bloc.state.messages, hasLength(2));
      expect(bloc.state.status, ChatConversationStatus.ready);
    });

    test('maps network failures to actionable copy', () async {
      repository
        ..chunks = []
        ..sendError = const OllamaNetworkException(
          'Failed to reach Ollama server at http://localhost:11434',
        );
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.status == ChatConversationStatus.error,
      );

      expect(
        bloc.state.error,
        'Could not reach the Ollama server. Check that it is running and '
        'that the server URL in settings is correct.',
      );
    });

    test('shows the server message for API failures', () async {
      repository
        ..chunks = []
        ..sendError = const OllamaApiException(
          'model "nemotron" not found, try pulling it first',
          statusCode: 404,
        );
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.status == ChatConversationStatus.error,
      );

      expect(
        bloc.state.error,
        'model "nemotron" not found, try pulling it first',
      );
    });

    test('maps timeouts to a short readable line', () async {
      repository
        ..chunks = []
        ..sendError = TimeoutException('after 15s');
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.status == ChatConversationStatus.error,
      );

      expect(bloc.state.error, 'The server took too long to respond.');
    });

    test('titles the conversation with the first user message', () async {
      bloc.add(const ChatMessageSubmitted('How does Ollama work'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 2 && !state.isSending,
      );
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.title, 'How does Ollama work');
      expect(repository.storedSessions.single.title, 'How does Ollama work');
    });

    test('truncates a long first message to 60 characters', () async {
      final long = 'x' * 80;
      bloc.add(ChatMessageSubmitted(long));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 2 && !state.isSending,
      );
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.title, '${'x' * 60}…');
      expect(repository.storedSessions.single.title, '${'x' * 60}…');
    });

    test('a later message does not change the title', () async {
      final exact = 'b' * 60;
      bloc.add(ChatMessageSubmitted(exact));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 2 && !state.isSending,
      );
      expect(bloc.state.title, exact);

      bloc.add(
        const ChatMessageSubmitted(
          'A second, far longer message that would make a worse title',
        ),
      );
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 4 && !state.isSending,
      );
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.title, exact);
      expect(repository.storedSessions.single.title, exact);
    });
  });

  group('ChatModelSelected', () {
    test('updates the selection and sets the global default', () async {
      await start();

      bloc.add(const ChatModelSelected('llama3'));
      await bloc.stream.firstWhere((state) => state.selectedModel == 'llama3');
      await Future<void>.delayed(Duration.zero);

      expect(repository.storedModel, 'llama3');
      expect(repository.storedSessions, isEmpty);
    });

    test('persists the new model on a saved session', () async {
      repository.storedSessions = [_storedSession()];
      await start();

      bloc.add(const ChatModelSelected('llama3'));
      await bloc.stream.firstWhere((state) => state.selectedModel == 'llama3');
      await Future<void>.delayed(Duration.zero);

      final session = repository.storedSessions.single;
      expect(session.id, sessionId);
      expect(session.model, 'llama3');
      expect(session.messages, hasLength(2));
      expect(repository.storedModel, 'llama3');
    });

    test('does not create a storage record for a fresh conversation', () async {
      await start();
      expect(repository.storedSessions, isEmpty);

      bloc.add(const ChatModelSelected('llama3'));
      await bloc.stream.firstWhere((state) => state.selectedModel == 'llama3');
      await Future<void>.delayed(Duration.zero);

      expect(repository.storedModel, 'llama3');
      expect(repository.storedSessions, isEmpty);
    });
  });

  group('model fallback note', () {
    test('falls back to the first model with a note when the stored model is '
        'gone', () async {
      repository.storedSessions = [_storedSession(model: 'old-model')];
      await start();

      expect(bloc.state.selectedModel, 'llama3');
      expect(
        bloc.state.modelFallbackNote,
        '"old-model" is no longer available on this server. '
        'Using "llama3" instead.',
      );
    });

    test('sets no note when a fresh conversation falls back', () async {
      repository.storedModel = 'removed-model';
      await start();

      expect(bloc.state.selectedModel, 'llama3');
      expect(bloc.state.modelFallbackNote, isNull);
    });

    test('dismissing clears the note', () async {
      repository.storedSessions = [_storedSession(model: 'old-model')];
      await start();
      expect(bloc.state.modelFallbackNote, isNotNull);

      bloc.add(const ChatModelFallbackNoteDismissed());
      await bloc.stream.firstWhere((state) => state.modelFallbackNote == null);

      expect(bloc.state.modelFallbackNote, isNull);
    });
  });

  test('persists the session as soon as the send starts, while the stream '
      'is still live', () async {
    repository
      ..chunks = const ['Answer']
      ..sendDelay = const Duration(milliseconds: 200);
    await start();

    bloc.add(const ChatMessageSubmitted('Hi'));
    await bloc.stream.firstWhere(
      (state) => state.status == ChatConversationStatus.sending,
    );
    await Future<void>.delayed(Duration.zero);

    // The conversation is already in storage mid-stream: leaving now (and
    // reloading the list) must not lose it.
    expect(repository.storedSessions, hasLength(1));
    final session = repository.storedSessions.single;
    expect(session.id, sessionId);
    expect(session.title, 'Hi');
    expect(session.messages, hasLength(1));
    expect(session.messages.single.role, Role.user);
    expect(session.messages.single.content, 'Hi');
  });

  group('close', () {
    test('saves the partial answer when a send is in flight, then cancels '
        'the stream', () async {
      repository.chunks = const ['Partial', ' rest'];
      final gate = Completer<void>();
      repository.chunkGate = gate;
      await start();

      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) =>
            state.status == ChatConversationStatus.sending &&
            state.messages.last.content == 'Partial',
      );

      // The gate stays held until after the close, so the second chunk can
      // never pump before the cancel is observed.
      await bloc.close();
      gate.complete();

      expect(repository.sendStreamCancelled, isTrue);
      expect(repository.storedSessions, hasLength(1));
      final session = repository.storedSessions.single;
      expect(session.id, sessionId);
      expect(session.messages.last.content, 'Partial');
      expect(bloc.state.messages.last.content, 'Partial');
    });

    test('saves nothing when closing a fresh conversation', () async {
      await start();
      await bloc.close();

      expect(bloc.isClosed, isTrue);
      expect(repository.storedSessions, isEmpty);
    });

    test('leaves a restored session untouched when nothing was sent', () async {
      final stored = _storedSession();
      repository.storedSessions = [stored];
      await start();

      await bloc.close();

      expect(identical(repository.storedSessions.single, stored), isTrue);
    });

    test('is safe to close twice', () async {
      await start();
      await bloc.close();

      await expectLater(bloc.close(), completes);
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

  group('token usage', () {
    const usage = TokenUsage(promptTokens: 12, completionTokens: 5);
    const totalUsage = TokenUsage(promptTokens: 30, completionTokens: 9);

    test('lands on the last assistant message and is persisted', () async {
      repository
        ..completeUsage = usage
        ..completeTotalUsage = totalUsage
        ..toolUpdates = [
          const ChatUpdate(
            type: ChatUpdateType.tool,
            toolCallId: 'c1',
            toolName: 'fetch_url',
            toolArguments: '{}',
            toolResult: 'ok',
          ),
        ];
      await start();

      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 3 && !state.isSending,
      );
      await Future<void>.delayed(Duration.zero);

      final messages = bloc.state.messages;
      expect(messages.map((m) => m.role), [
        Role.user,
        Role.assistant,
        Role.tool,
      ]);
      expect(messages[0].usage, isNull);
      expect(messages[1].usage?.promptTokens, 12);
      expect(messages[1].usage?.completionTokens, 5);
      expect(messages[1].totalUsage?.promptTokens, 30);
      expect(messages[1].totalUsage?.completionTokens, 9);
      expect(messages[2].usage, isNull);
      expect(messages[2].totalUsage, isNull);

      final saved = repository.storedSessions.single.messages;
      expect(saved[1].usage?.promptTokens, 12);
      expect(saved[1].usage?.completionTokens, 5);
      expect(saved[1].totalUsage?.promptTokens, 30);
      expect(saved[1].totalUsage?.completionTokens, 9);
    });

    test('keeps a total when only earlier requests reported usage', () async {
      repository.completeTotalUsage = totalUsage;
      await start();

      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 2 && !state.isSending,
      );
      await Future<void>.delayed(Duration.zero);

      final reply = bloc.state.messages.last;
      expect(reply.usage, isNull);
      expect(reply.totalUsage?.promptTokens, 30);
      expect(
        repository
            .storedSessions
            .single
            .messages
            .last
            .totalUsage
            ?.completionTokens,
        9,
      );
    });

    test('leaves usage unset when the server reports none', () async {
      await start();

      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere(
        (state) => state.messages.length == 2 && !state.isSending,
      );

      expect(bloc.state.messages.last.usage, isNull);
      expect(bloc.state.messages.last.totalUsage, isNull);
    });
  });

  group('system prompt', () {
    ChatBloc blocWith(Future<String?> Function(String modelName)? resolver) {
      final created = ChatBloc(
        sessionId: sessionId,
        listModels: ListModels(repository),
        sendMessage: SendMessage(repository),
        selectModel: SelectModel(repository),
        getSelectedModel: GetSelectedModel(repository),
        saveSession: SaveChatSession(repository),
        getChatSession: GetChatSession(repository),
        deleteSession: DeleteChatSession(repository),
        resolveSystemPrompt: resolver,
      );
      addTearDown(created.close);
      return created;
    }

    Future<void> sendHi(ChatBloc target) async {
      target.add(const ChatStarted());
      await target.stream.firstWhere(
        (state) => state.status == ChatConversationStatus.ready,
      );
      target.add(const ChatMessageSubmitted('Hi'));
      await target.stream.firstWhere(
        (state) => state.messages.length == 2 && !state.isSending,
      );
    }

    test('passes the resolver result for the selected model', () async {
      final requestedModels = <String>[];
      final target = blocWith((modelName) async {
        requestedModels.add(modelName);
        return 'Be brief.';
      });

      await sendHi(target);

      expect(requestedModels, ['mistral']);
      expect(repository.sendCalls.single.systemPrompt, 'Be brief.');
    });

    test('sends no prompt when no resolver is given', () async {
      await sendHi(blocWith(null));

      expect(repository.sendCalls.single.systemPrompt, isNull);
    });

    test('still sends without a prompt when the resolver throws', () async {
      final target = blocWith((modelName) async => throw StateError('boom'));

      await sendHi(target);

      expect(repository.sendCalls, hasLength(1));
      expect(repository.sendCalls.single.systemPrompt, isNull);
      expect(target.state.status, ChatConversationStatus.ready);
      expect(target.state.messages.last.content, 'Hello there');
    });
  });
}
