import 'dart:async';

import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_chat_repository.dart';

const _sessionId = 'session-1';

ChatSession _storedSession() {
  return ChatSession(
    id: _sessionId,
    model: 'mistral',
    title: 'Hi',
    messages: [
      Message(role: Role.user, content: 'Hi'),
      Message(role: Role.assistant, content: 'Hello there'),
    ],
    createdAt: DateTime.utc(2026, 1, 1),
    updatedAt: DateTime.utc(2026, 1, 1),
  );
}

void main() {
  late FakeChatRepository repository;
  late ChatBloc bloc;

  setUp(() {
    repository = FakeChatRepository(
      models: [testModel('llama3'), testModel('mistral')],
      storedModel: 'mistral',
      baseUrl: 'http://localhost',
    )..storedSessions = [_storedSession()];
    bloc = ChatBloc(
      sessionId: _sessionId,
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
    await bloc.stream.firstWhere((state) => state.status == .ready);
  }

  Future<void> clear() async {
    bloc.add(const ChatCleared());
    await bloc.stream.firstWhere((state) => state.messages.isEmpty);
    await pumpEventQueue();
  }

  Future<void> send(String text) async {
    bloc.add(ChatMessageSubmitted(text));
    await bloc.stream.firstWhere(
      (state) =>
          state.status == .ready &&
          state.messages.isNotEmpty &&
          state.messages.first.content == text,
    );
    await pumpEventQueue();
  }

  test(
    'clear empties the messages, resets the title and deletes the record',
    () async {
      await start();

      await clear();

      expect(bloc.state.messages, isEmpty);
      expect(bloc.state.title, 'New chat');
      expect(bloc.state.clearedCount, 1);
      expect(repository.deletedSessionIds, [_sessionId]);
      expect(repository.storedSessions, isEmpty);
    },
  );

  test(
    'undo restores and re-saves with the current model and original createdAt',
    () async {
      await start();
      await clear();
      bloc.add(const ChatModelSelected('llama3'));
      await bloc.stream.firstWhere((state) => state.selectedModel == 'llama3');

      bloc.add(const ChatClearUndone());
      await bloc.stream.firstWhere((state) => state.messages.isNotEmpty);
      await pumpEventQueue();

      expect(bloc.state.messages, hasLength(2));
      expect(bloc.state.title, 'Hi');
      final saved = repository.storedSessions.single;
      expect(saved.id, _sessionId);
      expect(saved.title, 'Hi');
      expect(saved.model, 'llama3');
      expect(saved.createdAt, DateTime.utc(2026, 1, 1));
      expect(saved.messages, hasLength(2));
    },
  );

  test('undo after a send is ignored', () async {
    await start();
    await clear();
    await send('New');

    bloc.add(const ChatClearUndone());
    await pumpEventQueue();

    expect(bloc.state.messages.first.content, 'New');
    expect(bloc.state.messages, hasLength(2));
    expect(repository.storedSessions.single.messages.first.content, 'New');
  });

  test('undo after a rename is ignored', () async {
    await start();
    await clear();
    bloc.add(const ChatRenamed('Renamed'));
    await bloc.stream.firstWhere((state) => state.title == 'Renamed');

    bloc.add(const ChatClearUndone());
    await pumpEventQueue();

    expect(bloc.state.messages, isEmpty);
    expect(bloc.state.title, 'Renamed');
  });

  test('a clear added mid-stream is dropped', () async {
    await start();
    final gate = Completer<void>();
    repository.chunkGate = gate;
    bloc.add(const ChatMessageSubmitted('Next'));
    await bloc.stream.firstWhere(
      (state) => state.isSending && state.messages.last.content.isNotEmpty,
    );

    bloc.add(const ChatCleared());
    gate.complete();
    await bloc.stream.firstWhere((state) => state.status == .ready);
    await pumpEventQueue();

    expect(bloc.state.messages, hasLength(4));
    expect(bloc.state.messages.last.content, 'Hello there');
    expect(bloc.state.clearedCount, 0);
    expect(repository.deletedSessionIds, isEmpty);
    expect(repository.storedSessions.single.messages, hasLength(4));
  });

  test('clear works after a failed reply', () async {
    await start();
    repository.sendError = Exception('boom');
    bloc.add(const ChatMessageSubmitted('Next'));
    await bloc.stream.firstWhere((state) => state.status == .error);
    expect(bloc.state.canClear, isTrue);

    await clear();

    expect(bloc.state.messages, isEmpty);
    expect(bloc.state.status, ChatConversationStatus.ready);
    expect(bloc.state.error, isNull);
  });

  test(
    'clear then an immediate send keeps the new message in storage',
    () async {
      await start();
      repository.deleteDelay = const Duration(milliseconds: 50);

      bloc
        ..add(const ChatCleared())
        ..add(const ChatMessageSubmitted('New'));
      await bloc.stream.firstWhere(
        (state) =>
            state.status == .ready &&
            state.messages.length == 2 &&
            state.messages.first.content == 'New',
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final saved = repository.storedSessions.single;
      expect(saved.messages.first.content, 'New');
      expect(saved.createdAt, DateTime.utc(2026, 1, 1));
    },
  );

  test('a delete failure leaves the conversation cleared', () async {
    await start();
    repository.deleteError = Exception('storage failed');

    await clear();

    expect(bloc.state.messages, isEmpty);
    expect(bloc.state.title, 'New chat');
    expect(bloc.state.status, ChatConversationStatus.ready);
    expect(bloc.state.error, isNull);
  });

  test('writes queued behind a send do not run once the bloc closes', () async {
    await start();
    final gate = Completer<void>();
    repository.chunkGate = gate;
    bloc
      ..add(const ChatMessageSubmitted('Next'))
      ..add(const ChatCleared())
      ..add(const ChatModelSelected('llama3'));
    await bloc.stream.firstWhere((state) => state.isSending);

    await bloc.close();
    await pumpEventQueue();

    expect(repository.deletedSessionIds, isEmpty);
    expect(repository.storedModel, 'mistral');
    expect(repository.sendStreamCancelled, isTrue);
  });

  test('undo without a clear does nothing', () async {
    await start();

    bloc.add(const ChatClearUndone());
    await pumpEventQueue();

    expect(bloc.state.messages, hasLength(2));
    expect(repository.storedSessions.single.messages, hasLength(2));
  });

  test('clear is ignored when there are no messages', () async {
    repository.storedSessions = [];
    await start();

    bloc.add(const ChatCleared());
    await pumpEventQueue();

    expect(bloc.state.clearedCount, 0);
    expect(repository.deletedSessionIds, isEmpty);
  });
}
