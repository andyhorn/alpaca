import 'dart:async';

import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_chat_repository.dart';

void main() {
  late FakeChatRepository repository;
  late ChatBloc bloc;
  const sessionId = 'session-1';

  ChatBloc buildBloc({Future<String?> Function(String)? resolveSystemPrompt}) {
    return ChatBloc(
      sessionId: sessionId,
      listModels: ListModels(repository),
      sendMessage: SendMessage(repository),
      selectModel: SelectModel(repository),
      getSelectedModel: GetSelectedModel(repository),
      saveSession: SaveChatSession(repository),
      getChatSession: GetChatSession(repository),
      deleteSession: DeleteChatSession(repository),
      resolveSystemPrompt: resolveSystemPrompt,
    );
  }

  setUp(() {
    repository = FakeChatRepository(
      models: [testModel('llama3'), testModel('mistral')],
      storedModel: 'mistral',
      baseUrl: 'http://localhost',
      chunks: const ['Partial', ' rest'],
    );
    bloc = buildBloc();
    addTearDown(bloc.close);
  });

  Future<void> start() async {
    bloc.add(const ChatStarted());
    await bloc.stream.firstWhere(
      (state) => state.status == ChatConversationStatus.ready,
    );
  }

  Future<void> submitAndAwaitPartial(String text) async {
    bloc.add(ChatMessageSubmitted(text));
    await bloc.stream.firstWhere(
      (state) => state.isSending && state.messages.last.content == 'Partial',
    );
  }

  Future<void> stop() async {
    bloc.add(const ChatStopped());
    await bloc.stream.firstWhere(
      (state) => state.status == ChatConversationStatus.ready,
    );
  }

  group('ChatStopped', () {
    test('keeps the partial reply, frees the input and persists it', () async {
      final gate = Completer<void>();
      repository.chunkGate = gate;
      await start();
      await submitAndAwaitPartial('Hi');

      await stop();

      expect(bloc.state.canSend, isTrue);
      expect(bloc.state.messages.last.content, 'Partial');

      gate.complete();
      await pumpEventQueue();

      expect(repository.sendStreamCancelled, isTrue);
      expect(bloc.state.status, ChatConversationStatus.ready);
      expect(bloc.state.messages.last.content, 'Partial');
      final session = repository.storedSessions.single;
      expect(session.messages.map((m) => m.content), ['Hi', 'Partial']);
    });

    test('flags the partial reply as stopped, in state and storage', () async {
      final gate = Completer<void>();
      repository.chunkGate = gate;
      await start();
      await submitAndAwaitPartial('Hi');

      await stop();
      gate.complete();
      await pumpEventQueue();

      expect(bloc.state.messages.map((m) => m.stopped), [false, true]);
      final session = repository.storedSessions.single;
      expect(session.messages.map((m) => m.stopped), [false, true]);
    });

    test('before the first chunk drops the empty placeholder', () async {
      final gate = Completer<void>();
      repository.startGate = gate;
      await start();
      bloc.add(const ChatMessageSubmitted('Hi'));
      await bloc.stream.firstWhere((state) => state.isSending);
      await pumpEventQueue();

      await stop();

      expect(bloc.state.messages.map((m) => m.role), [Role.user]);
      gate.complete();
      await pumpEventQueue();

      expect(repository.sendStreamCancelled, isTrue);
      expect(bloc.state.messages.map((m) => m.role), [Role.user]);
      final session = repository.storedSessions.single;
      expect(session.messages.map((m) => m.role), [Role.user]);
      expect(session.messages.single.content, 'Hi');
    });

    test('during the pre-stream awaits issues no send', () async {
      final promptGate = Completer<String?>();
      final resolving = Completer<void>();
      await bloc.close();
      bloc = buildBloc(
        resolveSystemPrompt: (_) {
          resolving.complete();
          return promptGate.future;
        },
      );
      addTearDown(bloc.close);
      await start();
      bloc.add(const ChatMessageSubmitted('Hi'));
      await resolving.future;

      await stop();
      promptGate.complete('Be brief.');
      await pumpEventQueue();

      expect(repository.sendCalls, isEmpty);
      expect(bloc.state.status, ChatConversationStatus.ready);
      expect(bloc.state.messages.map((m) => m.role), [Role.user]);
      expect(repository.storedSessions.single.messages.single.content, 'Hi');
    });

    test('is a no-op when nothing is sending', () async {
      await start();
      final states = <ChatState>[];
      final subscription = bloc.stream.listen(states.add);
      addTearDown(subscription.cancel);

      bloc
        ..add(const ChatStopped())
        ..add(const ChatStopped());
      await pumpEventQueue();

      expect(states, isEmpty);
    });

    test('a stale stop does not cancel the next send', () async {
      repository.chunks = const ['Hello', ' there'];
      await start();
      bloc.add(const ChatStopped());
      await pumpEventQueue();

      bloc.add(const ChatMessageSubmitted('Hi'));
      await pumpEventQueue();

      expect(bloc.state.status, ChatConversationStatus.ready);
      expect(bloc.state.messages.last.content, 'Hello there');
    });

    test('a second stop while stopping is ignored', () async {
      final gate = Completer<void>();
      repository.chunkGate = gate;
      await start();
      await submitAndAwaitPartial('Hi');

      bloc
        ..add(const ChatStopped())
        ..add(const ChatStopped());
      await bloc.stream.firstWhere(
        (state) => state.status == ChatConversationStatus.ready,
      );
      gate.complete();
      await pumpEventQueue();

      expect(bloc.state.messages.last.content, 'Partial');
      expect(repository.storedSessions.single.messages, hasLength(2));
    });

    test('a new send right after sends the partial in its history', () async {
      final gate = Completer<void>();
      repository.chunkGate = gate;
      await start();
      await submitAndAwaitPartial('Hi');

      await stop();
      bloc.add(const ChatMessageSubmitted('Next'));
      gate.complete();
      await pumpEventQueue();

      expect(repository.sendCalls, hasLength(2));
      final history = repository.sendCalls.last.history;
      expect(history.map((m) => m.content), ['Hi', 'Partial']);
      final session = repository.storedSessions.single;
      expect(session.messages.map((m) => m.content), [
        'Hi',
        'Partial',
        'Next',
        'Partial rest',
      ]);
    });

    test('a clear right after is applied after the partial is saved', () async {
      final gate = Completer<void>();
      repository.chunkGate = gate;
      await start();
      await submitAndAwaitPartial('Hi');

      await stop();
      bloc.add(const ChatCleared());
      gate.complete();
      await pumpEventQueue();

      expect(repository.deletedSessionIds, [sessionId]);
      expect(repository.storedSessions, isEmpty);
      expect(bloc.state.messages, isEmpty);
    });

    test('closing right after still saves the partial reply', () async {
      final gate = Completer<void>();
      repository.chunkGate = gate;
      await start();
      await submitAndAwaitPartial('Hi');

      await stop();
      await bloc.close();
      gate.complete();
      await pumpEventQueue();

      final session = repository.storedSessions.single;
      expect(session.messages.last.content, 'Partial');
    });
  });
}
