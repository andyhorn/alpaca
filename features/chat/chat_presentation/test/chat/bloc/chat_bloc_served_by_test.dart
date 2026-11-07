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
    );
    addTearDown(bloc.close);
  });

  Future<void> sendHello() async {
    bloc.add(const ChatStarted());
    await bloc.stream.firstWhere(
      (state) => state.status == ChatConversationStatus.ready,
    );
    bloc.add(const ChatMessageSubmitted('Hello'));
    await bloc.stream.firstWhere(
      (state) =>
          state.status == ChatConversationStatus.ready &&
          state.messages.isNotEmpty,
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
  });
}
