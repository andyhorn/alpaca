import 'dart:async';

import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_chat_repository.dart';

const _sessionId = 'session-1';

void main() {
  late FakeChatRepository repository;
  late ChatBloc bloc;

  setUp(() {
    repository = FakeChatRepository(
      models: [testModel('llama3'), testModel('mistral')],
      storedModel: 'mistral',
      baseUrl: 'http://localhost',
    );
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

  Future<void> send(String text) async {
    bloc.add(ChatMessageSubmitted(text));
    await bloc.stream.firstWhere(
      (state) => state.status == .ready && state.messages.length >= 2,
    );
    await pumpEventQueue();
  }

  Future<void> rename(String title) async {
    bloc.add(ChatRenamed(title));
    await pumpEventQueue();
  }

  test('sets and persists the title when there are messages', () async {
    await start();
    await send('Hi');

    await rename('Renamed');

    expect(bloc.state.title, 'Renamed');
    expect(repository.storedSessions.single.title, 'Renamed');
  });

  test('a renamed empty chat keeps its title through the first send', () async {
    await start();
    await rename('Mine');
    expect(repository.storedSessions, isEmpty);

    await send('Hi');

    expect(bloc.state.title, 'Mine');
    expect(repository.storedSessions.single.title, 'Mine');
  });

  test('trims and truncates the title to 60 characters', () async {
    await start();

    await rename('  ${'a' * 70}  ');

    expect(bloc.state.title, '${'a' * 60}…');
  });

  test('ignores an empty title', () async {
    await start();
    await send('Hi');

    await rename('   ');

    expect(bloc.state.title, 'Hi');
    expect(repository.storedSessions.single.title, 'Hi');
  });

  test('a rename added mid-stream is dropped', () async {
    await start();
    final gate = Completer<void>();
    repository.chunkGate = gate;
    bloc.add(const ChatMessageSubmitted('Hi'));
    await bloc.stream.firstWhere(
      (state) => state.isSending && state.messages.last.content.isNotEmpty,
    );

    bloc.add(const ChatRenamed('Renamed'));
    gate.complete();
    await bloc.stream.firstWhere((state) => state.status == .ready);
    await pumpEventQueue();

    expect(bloc.state.title, 'Hi');
    expect(repository.storedSessions.single.title, 'Hi');
  });
}
