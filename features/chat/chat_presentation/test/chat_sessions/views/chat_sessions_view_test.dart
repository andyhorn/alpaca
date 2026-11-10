import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/chat_presentation.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_chat_repository.dart';

void main() {
  ChatSession testSession({
    String id = 's1',
    String title = 'Hello',
    String model = 'llama3',
    DateTime? updatedAt,
  }) {
    return ChatSession(
      id: id,
      model: model,
      title: title,
      messages: [
        Message(role: Role.user, content: title),
        Message(role: Role.assistant, content: 'Hello there'),
      ],
      createdAt: DateTime(2026, 11, 1),
      updatedAt: updatedAt,
    );
  }

  Future<FakeChatRepository> pumpSessions(
    WidgetTester tester, {
    required FakeChatRepository repository,
    required ValueChanged<String> onOpenSession,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChatSessionsScreen(
          repository: repository,
          onOpenSession: onOpenSession,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('renders each session with title, model, and relative time', (
    tester,
  ) async {
    final fake = FakeChatRepository()
      ..storedSessions = [
        testSession(
          updatedAt: clock.now().subtract(const Duration(days: 2)),
        ),
        testSession(
          id: 's2',
          title: 'World',
          model: 'mistral',
          updatedAt: clock.now().subtract(const Duration(minutes: 5)),
        ),
      ];
    await pumpSessions(tester, repository: fake, onOpenSession: (_) {});

    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('World'), findsOneWidget);
    expect(find.text('llama3 · 2d ago'), findsOneWidget);
    expect(find.text('mistral · 5m ago'), findsOneWidget);
  });

  testWidgets('shows the fallback title for a session with an empty title', (
    tester,
  ) async {
    final fake = FakeChatRepository()
      ..storedSessions = [testSession(title: '')];
    await pumpSessions(tester, repository: fake, onOpenSession: (_) {});

    expect(
      find.descendant(
        of: find.byType(ChatSessionCard),
        matching: find.text('New chat'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows the empty state when there are no sessions', (
    tester,
  ) async {
    await pumpSessions(
      tester,
      repository: FakeChatRepository(),
      onOpenSession: (_) {},
    );

    expect(find.text('No chats yet'), findsOneWidget);
    expect(find.text('Start a new conversation.'), findsOneWidget);
  });

  testWidgets('tapping a row opens that session', (tester) async {
    final opened = <String>[];
    final fake = FakeChatRepository()
      ..storedSessions = [testSession(), testSession(id: 's2', title: 'World')];
    await pumpSessions(tester, repository: fake, onOpenSession: opened.add);

    await tester.tap(find.text('World'));
    await tester.pump();

    expect(opened, ['s2']);
  });

  testWidgets('the new-chat action opens a conversation with a fresh id', (
    tester,
  ) async {
    final opened = <String>[];
    await pumpSessions(
      tester,
      repository: FakeChatRepository(),
      onOpenSession: opened.add,
    );

    await tester.tap(find.text('New chat'));
    await tester.pump();

    expect(opened, hasLength(1));
    expect(
      opened.single,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-'
          r'[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
  });

  testWidgets('deleting a session asks for confirmation and removes the row', (
    tester,
  ) async {
    final fake = FakeChatRepository()
      ..storedSessions = [testSession(), testSession(id: 's2', title: 'World')];
    await pumpSessions(tester, repository: fake, onOpenSession: (_) {});

    await tester.tap(find.byTooltip('Chat options').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete chat?'), findsOneWidget);
    expect(find.textContaining('"Hello"'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(fake.storedSessions, hasLength(1));
    expect(fake.storedSessions.single.id, 's2');
    expect(find.text('Hello'), findsNothing);
    expect(find.text('World'), findsOneWidget);
  });

  testWidgets('cancelling the delete dialog deletes nothing', (tester) async {
    final fake = FakeChatRepository()
      ..storedSessions = [testSession(), testSession(id: 's2', title: 'World')];
    await pumpSessions(tester, repository: fake, onOpenSession: (_) {});

    await tester.tap(find.byTooltip('Chat options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(fake.storedSessions, hasLength(2));
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('shows an error banner that retries', (tester) async {
    final fake = FakeChatRepository()..loadSessionsError = 'storage unreadable';
    await pumpSessions(tester, repository: fake, onOpenSession: (_) {});

    expect(find.text('storage unreadable'), findsOneWidget);
    expect(find.text('No chats yet'), findsOneWidget);

    fake
      ..loadSessionsError = null
      ..storedSessions = [testSession()];
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('storage unreadable'), findsNothing);
  });

  testWidgets('dismissing the error banner hides it', (tester) async {
    final fake = FakeChatRepository()..loadSessionsError = 'storage unreadable';
    await pumpSessions(tester, repository: fake, onOpenSession: (_) {});

    expect(find.text('storage unreadable'), findsOneWidget);

    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pumpAndSettle();

    expect(find.text('storage unreadable'), findsNothing);
    expect(find.text('No chats yet'), findsOneWidget);
  });
}
