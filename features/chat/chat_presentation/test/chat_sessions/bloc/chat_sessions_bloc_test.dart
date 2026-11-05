import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_chat_repository.dart';

void main() {
  late FakeChatRepository repository;
  late ChatSessionsBloc bloc;

  setUp(() {
    repository = FakeChatRepository();
    bloc = ChatSessionsBloc(
      getChatHistory: GetChatHistory(repository),
      deleteChatSession: DeleteChatSession(repository),
    );
    addTearDown(bloc.close);
  });

  ChatSession testSession({String id = 's1', String title = 'Hello'}) {
    return ChatSession(
      id: id,
      model: 'llama3',
      title: title,
      messages: [
        Message(role: Role.user, content: title),
        Message(role: Role.assistant, content: 'Hello there'),
      ],
      createdAt: DateTime(2026, 11, 1),
    );
  }

  test('starts in the loading state', () {
    expect(bloc.state.isLoading, isTrue);
    expect(bloc.state.error, isNull);
    expect(bloc.state.sessions, isEmpty);
    expect(bloc.state.deletingId, isNull);
  });

  group('ChatSessionsLoadRequested', () {
    test('populates the sessions', () async {
      repository.storedSessions = [testSession()];
      bloc.add(const ChatSessionsLoadRequested());
      await bloc.stream.firstWhere((state) => !state.isLoading);

      expect(bloc.state.sessions, hasLength(1));
      expect(bloc.state.sessions.single.id, 's1');
      expect(bloc.state.error, isNull);
    });

    test('sets an error when the history fails to load', () async {
      repository.loadSessionsError = 'storage unreadable';
      bloc.add(const ChatSessionsLoadRequested());
      await bloc.stream.firstWhere((state) => state.error != null);

      expect(bloc.state.isLoading, isFalse);
      expect(bloc.state.error, 'storage unreadable');
      expect(bloc.state.sessions, isEmpty);
    });
  });

  group('ChatSessionDeleteConfirmed', () {
    setUp(() async {
      repository.storedSessions = [
        testSession(),
        testSession(id: 's2', title: 'World'),
      ];
      bloc.add(const ChatSessionsLoadRequested());
      await bloc.stream.firstWhere((state) => !state.isLoading);
    });

    test('marks the session as deleting, then removes it', () async {
      final observed = <ChatSessionsState>[];
      final subscription = bloc.stream.listen(observed.add);
      addTearDown(subscription.cancel);

      bloc.add(const ChatSessionDeleteConfirmed('s1'));
      await bloc.stream.firstWhere(
        (state) => state.deletingId == null && state.sessions.length == 1,
      );
      await pumpEventQueue();

      expect(observed.any((state) => state.deletingId == 's1'), isTrue);
      expect(bloc.state.deletingId, isNull);
      expect(bloc.state.sessions.single.id, 's2');
      expect(repository.storedSessions.single.id, 's2');
    });
  });
}
