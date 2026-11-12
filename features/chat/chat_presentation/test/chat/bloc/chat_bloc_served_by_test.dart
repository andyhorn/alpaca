import 'dart:async';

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
      baseUrl: 'http://localhost',
    );
    bloc = ChatBloc(
      sessionId: 'session-1',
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

  Future<void> sendHello() async {
    bloc.add(const ChatStarted());
    await bloc.stream.firstWhere((state) => state.status == .ready);
    bloc.add(const ChatMessageSubmitted('Hello'));
    await bloc.stream.firstWhere(
      (state) => state.status == .ready && state.messages.isNotEmpty,
    );
  }

  group('servedBy', () {
    test('a mismatch sets the note and does not block the reply', () async {
      repository.servedBy = 'llama3';

      await sendHello();

      final note = bloc.state.modelFallbackNote;
      expect(note, isNotNull);
      expect(note, contains('"llama3"'));
      expect(note, contains('"mistral"'));
      expect(note, isNot(contains('no longer available')));
      expect(bloc.state.messages.last.content, 'Hello there');
      expect(bloc.state.status, ChatConversationStatus.ready);
    });

    test('a mismatch on a thinking update sets the note', () async {
      repository
        ..servedBy = 'llama3'
        ..chunks = const []
        ..thinkingChunks = const ['hmm'];

      await sendHello();

      expect(bloc.state.modelFallbackNote, isNotNull);
    });

    test('a match does not set the note', () async {
      repository.servedBy = 'mistral';

      await sendHello();

      expect(bloc.state.modelFallbackNote, isNull);
    });

    test('an update with no servedBy does not set the note', () async {
      await sendHello();

      expect(bloc.state.modelFallbackNote, isNull);
    });

    test('the note can be dismissed', () async {
      repository.servedBy = 'llama3';
      await sendHello();

      bloc.add(const ChatModelFallbackNoteDismissed());
      await bloc.stream.firstWhere((state) => state.modelFallbackNote == null);

      expect(bloc.state.modelFallbackNote, isNull);
    });

    test('a dismiss mid-stream holds against later chunks', () async {
      final gate = Completer<void>();
      repository
        ..servedBy = 'llama3'
        ..chunkGate = gate;
      bloc.add(const ChatStarted());
      await bloc.stream.firstWhere((state) => state.status == .ready);

      bloc.add(const ChatMessageSubmitted('Hello'));
      await bloc.stream.firstWhere((state) => state.modelFallbackNote != null);
      bloc.add(const ChatModelFallbackNoteDismissed());
      await bloc.stream.firstWhere((state) => state.modelFallbackNote == null);
      gate.complete();
      await bloc.stream.firstWhere((state) => state.status == .ready);

      expect(bloc.state.messages.last.content, 'Hello there');
      expect(bloc.state.modelFallbackNote, isNull);
    });

    test('a later matching turn clears the note', () async {
      repository.servedBy = 'llama3';
      await sendHello();
      expect(bloc.state.modelFallbackNote, isNotNull);

      repository.servedBy = 'mistral';
      bloc.add(const ChatMessageSubmitted('Again'));
      await bloc.stream.firstWhere((state) => state.status == .sending);
      await bloc.stream.firstWhere((state) => state.status == .ready);

      expect(bloc.state.modelFallbackNote, isNull);
    });

    test(
      'submitting clears the note while the turn is still sending',
      () async {
        repository.servedBy = 'llama3';
        await sendHello();
        repository.chunkGate = Completer<void>();

        bloc.add(const ChatMessageSubmitted('Again'));
        await bloc.stream.firstWhere((state) => state.status == .sending);

        expect(bloc.state.modelFallbackNote, isNull);
      },
    );

    test('selecting a model clears the note', () async {
      repository.servedBy = 'llama3';
      await sendHello();
      expect(bloc.state.modelFallbackNote, isNotNull);

      bloc.add(const ChatModelSelected('llama3'));
      await bloc.stream.firstWhere((state) => state.modelFallbackNote == null);

      expect(bloc.state.selectedModel, 'llama3');
    });

    test('the restore note survives a submit', () async {
      repository.storedSessions = [
        ChatSession(
          id: 'session-1',
          model: 'old-model',
          title: 'Hi',
          messages: [
            Message(role: .user, content: 'Hi'),
            Message(role: .assistant, content: 'Hello there'),
          ],
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
        ),
      ];
      bloc.add(const ChatStarted());
      await bloc.stream.firstWhere((state) => state.status == .ready);
      final restoreNote = bloc.state.modelFallbackNote;
      expect(restoreNote, contains('no longer available'));

      bloc.add(const ChatMessageSubmitted('Again'));
      await bloc.stream.firstWhere((state) => state.status == .sending);
      await bloc.stream.firstWhere((state) => state.status == .ready);

      expect(bloc.state.modelFallbackNote, restoreNote);
    });
  });
}
