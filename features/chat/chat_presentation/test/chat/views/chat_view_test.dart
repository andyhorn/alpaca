import 'dart:async';

import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_chat_repository.dart';

void main() {
  Future<FakeChatRepository> pumpChat(
    WidgetTester tester, {
    FakeChatRepository? repository,
    String? sessionId,
    VoidCallback? onNewChat,
  }) async {
    final fake =
        repository ??
        FakeChatRepository(
          models: [testModel('llama3'), testModel('mistral')],
          storedModel: 'llama3',
        );
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          repository: fake,
          sessionId: sessionId,
          onNewChat: onNewChat,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return fake;
  }

  ChatSession storedSession({
    String id = 'session-1',
    String model = 'llama3',
    String title = 'Earlier',
  }) {
    return ChatSession(
      id: id,
      model: model,
      title: title,
      messages: [
        Message(role: Role.user, content: 'Earlier question'),
        Message(role: Role.assistant, content: 'Earlier answer'),
      ],
      createdAt: DateTime.utc(2026, 1, 1),
    );
  }

  testWidgets('shows the empty state once models load', (tester) async {
    await pumpChat(tester);

    expect(find.text('New chat'), findsOneWidget);
    expect(find.text('Start a conversation'), findsOneWidget);
    expect(find.text('llama3'), findsOneWidget);
    expect(find.text('No models found'), findsNothing);
  });

  testWidgets('shows a no-models state when the server has none', (
    tester,
  ) async {
    await pumpChat(tester, repository: FakeChatRepository());

    expect(find.text('No models found'), findsOneWidget);
    expect(find.text('Send a message'), findsNothing);
  });

  testWidgets('the no-models state names no particular server', (tester) async {
    await pumpChat(tester, repository: FakeChatRepository());

    expect(
      find.text('Start your server and add a model, then retry to load them.'),
      findsOneWidget,
    );
  });

  testWidgets('shows the session title in the app bar', (tester) async {
    final fake = FakeChatRepository(
      models: [testModel('llama3'), testModel('mistral')],
      storedModel: 'llama3',
    )..storedSessions = [storedSession()];

    await pumpChat(tester, repository: fake, sessionId: 'session-1');

    expect(find.text('Earlier'), findsOneWidget);
  });

  testWidgets(
    'renders thinking as a collapsible section that starts collapsed',
    (tester) async {
      final repository =
          FakeChatRepository(
              models: [testModel('llama3')],
              storedModel: 'llama3',
            )
            ..chunks = const []
            ..thinkingChunks = const ['Working it out.'];
      await pumpChat(tester, repository: repository);

      await tester.enterText(find.byType(EditableText), 'Hi');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();

      expect(find.text('Thought process'), findsOneWidget);
      expect(find.text('Working it out.'), findsNothing);

      final toggleSize = tester.getSize(
        find.ancestor(
          of: find.text('Thought process'),
          matching: find.byType(InkWell),
        ),
      );
      expect(toggleSize.height, greaterThanOrEqualTo(30));

      await tester.tap(find.text('Thought process'));
      await tester.pumpAndSettle();

      expect(find.text('Working it out.'), findsOneWidget);
    },
  );

  testWidgets('shows a tool call and its result in one bubble', (tester) async {
    final session = ChatSession(
      id: 'session-1',
      model: 'llama3',
      title: 'Tools',
      messages: [
        Message(role: Role.user, content: 'What time is it?'),
        Message(
          role: Role.assistant,
          content: '',
          toolCalls: [
            ToolCall(id: 'c1', name: 'current_datetime', arguments: '{}'),
          ],
        ),
        Message(
          role: Role.tool,
          content: '2026-11-11T22:57:00Z',
          toolResults: [
            const ToolResult(toolCallId: 'c1', content: '2026-11-11T22:57:00Z'),
          ],
        ),
      ],
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final fake = FakeChatRepository(
      models: [testModel('llama3')],
      storedModel: 'llama3',
    )..storedSessions = [session];
    await pumpChat(tester, repository: fake, sessionId: 'session-1');

    expect(find.text('Tool'), findsNothing);
    expect(find.text('current_datetime'), findsOneWidget);
    expect(find.text('2026-11-11T22:57:00Z'), findsNothing);

    await tester.tap(find.text('current_datetime'));
    await tester.pump();

    expect(find.text('2026-11-11T22:57:00Z'), findsOneWidget);
  });

  testWidgets('groups a tool-calling reply into one bubble', (tester) async {
    final session = ChatSession(
      id: 'session-1',
      model: 'llama3',
      title: 'Tools',
      messages: [
        Message(role: Role.user, content: 'What time is it?'),
        Message(
          role: Role.assistant,
          content: '',
          thinking: 'Need the clock.',
          toolCalls: [
            ToolCall(id: 'c1', name: 'current_datetime', arguments: '{}'),
          ],
        ),
        Message(
          role: Role.tool,
          content: 'noon',
          toolResults: [const ToolResult(toolCallId: 'c1', content: 'noon')],
        ),
        Message(role: Role.assistant, content: 'It is noon.'),
      ],
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final fake = FakeChatRepository(
      models: [testModel('llama3')],
      storedModel: 'llama3',
    )..storedSessions = [session];
    await pumpChat(tester, repository: fake, sessionId: 'session-1');

    expect(find.text('Assistant'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);

    final toolY = tester.getTopLeft(find.text('current_datetime')).dy;
    final answerY = tester.getTopLeft(find.text('It is noon.')).dy;
    expect(toolY, lessThan(answerY));
  });

  testWidgets('sends a message and renders the streamed reply', (tester) async {
    final fake = await pumpChat(tester);

    await tester.enterText(find.byType(TextField), 'Hi');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    // The first message also titles the conversation, so it appears in the
    // app bar as well as its bubble.
    expect(find.text('Hi'), findsNWidgets(2));
    expect(find.text('Hello there'), findsOneWidget);
    expect(fake.sendCalls.single.message, 'Hi');
    expect(fake.sendCalls.single.modelName, 'llama3');
    expect(find.byTooltip('Clear chat'), findsNothing);
  });

  testWidgets(
    'hides the new-chat action when the screen provides no callback',
    (tester) async {
      await pumpChat(tester);

      expect(find.byTooltip('New chat'), findsNothing);
    },
  );

  testWidgets('starts a new chat from the app bar', (tester) async {
    var newChatTapped = false;
    await pumpChat(tester, onNewChat: () => newChatTapped = true);

    await tester.tap(find.byTooltip('New chat'));
    await tester.pump();

    expect(newChatTapped, isTrue);
  });

  testWidgets('shows a dismissible note when the session model is missing', (
    tester,
  ) async {
    final fake = FakeChatRepository(
      models: [testModel('llama3'), testModel('mistral')],
      storedModel: 'llama3',
    )..storedSessions = [storedSession(model: 'old-model', title: 'Old')];
    await pumpChat(tester, repository: fake, sessionId: 'session-1');

    expect(find.textContaining('is no longer available'), findsOneWidget);

    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pump();

    expect(find.textContaining('is no longer available'), findsNothing);
  });

  testWidgets('shows an error banner when loading models fails', (
    tester,
  ) async {
    final fake = FakeChatRepository()..listError = Exception('server offline');
    await pumpChat(tester, repository: fake);

    expect(find.textContaining('server offline'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('switches the model from the app bar', (tester) async {
    final fake = await pumpChat(tester);

    await tester.tap(find.byType(MenuAnchor));
    await tester.pumpAndSettle();
    await tester.tap(find.text('mistral').last);
    await tester.pumpAndSettle();

    expect(fake.storedModel, 'mistral');
  });

  group('slash commands', () {
    Future<FakeChatRepository> pumpStoredChat(WidgetTester tester) {
      return pumpChat(
        tester,
        repository: FakeChatRepository(
          models: [testModel('llama3'), testModel('mistral')],
          storedModel: 'llama3',
        )..storedSessions = [storedSession()],
        sessionId: 'session-1',
      );
    }

    Future<void> runCommand(WidgetTester tester, String typed) async {
      await tester.enterText(find.byType(TextField), typed);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    }

    testWidgets('/clear shows the snackbar and Undo restores the messages', (
      tester,
    ) async {
      await pumpStoredChat(tester);

      await runCommand(tester, '/clear');

      expect(find.text('Conversation cleared'), findsOneWidget);
      expect(find.text('Earlier question'), findsNothing);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(find.text('Earlier question'), findsOneWidget);
      expect(find.text('Earlier'), findsOneWidget);
    });

    testWidgets('the cleared snackbar times out', (tester) async {
      await pumpStoredChat(tester);

      await runCommand(tester, '/clear');
      // Settling finishes the entrance animation, which starts the timer.
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Conversation cleared'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Conversation cleared'), findsNothing);
    });

    testWidgets('a rename hides the snackbar and sets the title', (
      tester,
    ) async {
      await pumpStoredChat(tester);
      await runCommand(tester, '/clear');

      await tester.enterText(find.byType(TextField), '/rename Plans');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();

      expect(find.text('Conversation cleared'), findsNothing);
      expect(find.text('Plans'), findsOneWidget);
    });

    testWidgets('a submit hides the snackbar', (tester) async {
      await pumpStoredChat(tester);
      await runCommand(tester, '/clear');

      await tester.enterText(find.byType(TextField), 'Hi');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();

      expect(find.text('Conversation cleared'), findsNothing);
    });

    testWidgets('/new is offered only when onNewChat is set', (tester) async {
      await pumpChat(tester);
      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();
      expect(find.text('/summarize'), findsOneWidget);
      expect(find.text('/new'), findsNothing);

      var opened = 0;
      await pumpChat(tester, onNewChat: () => opened++);
      await runCommand(tester, '/new');

      expect(opened, 1);
    });

    testWidgets('/clear is hidden while a reply streams', (tester) async {
      final fake = await pumpStoredChat(tester);
      final gate = Completer<void>();
      fake.chunkGate = gate;
      await tester.enterText(find.byType(TextField), 'Next');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();

      expect(find.text('/summarize'), findsOneWidget);
      expect(find.text('/clear'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
    });
    testWidgets('/clear is not offered on an empty chat', (tester) async {
      await pumpChat(tester);

      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();

      expect(find.text('/summarize'), findsOneWidget);
      expect(find.text('/clear'), findsNothing);
    });

    testWidgets('/status opens the status dialog', (tester) async {
      await pumpStoredChat(tester);

      await runCommand(tester, '/status');

      expect(find.text('Conversation status'), findsOneWidget);
      expect(find.text('1 sent · 1 reply'), findsOneWidget);
      expect(
        find.text('Not reported by server · Unknown (model not loaded)'),
        findsOneWidget,
      );
    });

    testWidgets('/status reads the context window of the selected model', (
      tester,
    ) async {
      final withUsage = ChatSession(
        id: 'session-1',
        model: 'llama3',
        title: 'Earlier',
        messages: [
          Message(role: Role.user, content: 'Earlier question'),
          Message(
            role: Role.assistant,
            content: 'Earlier answer',
            usage: const TokenUsage(promptTokens: 300, completionTokens: 50),
          ),
        ],
        createdAt: DateTime.utc(2026, 1, 1),
      );
      final fake =
          FakeChatRepository(
              models: [testModel('llama3'), testModel('mistral')],
              storedModel: 'llama3',
            )
            ..storedSessions = [withUsage]
            ..contextLengthResult = 8192;
      await pumpChat(tester, repository: fake, sessionId: 'session-1');

      await runCommand(tester, '/status');

      expect(find.text('350 / 8,192 tokens'), findsOneWidget);
      expect(fake.contextLengthCalls, ['llama3']);
    });

    testWidgets('the snackbar shows once per clear', (tester) async {
      await pumpStoredChat(tester);
      await runCommand(tester, '/clear');
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text('Conversation cleared'), findsNothing);

      await tester.enterText(find.byType(TextField), 'Hi');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(find.text('Conversation cleared'), findsNothing);

      await runCommand(tester, '/clear');
      expect(find.text('Conversation cleared'), findsOneWidget);
    });

    for (final accessibleNavigation in [false, true]) {
      testWidgets('leaving the chat hides the snackbar '
          '(accessibleNavigation: $accessibleNavigation)', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(
              accessibleNavigation: accessibleNavigation,
            );
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await pumpStoredChat(tester);
        await runCommand(tester, '/clear');
        expect(find.text('Conversation cleared'), findsOneWidget);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: Text('Elsewhere'))),
        );
        await tester.pumpAndSettle();

        expect(find.text('Elsewhere'), findsOneWidget);
        expect(find.text('Conversation cleared'), findsNothing);
      });
    }
  });

  group('stop', () {
    testWidgets('the Stop button ends the reply and keeps the partial', (
      tester,
    ) async {
      final fake = FakeChatRepository(
        models: [testModel('llama3')],
        storedModel: 'llama3',
        chunks: const ['Partial', ' rest'],
      )..chunkGate = Completer<void>();
      await pumpChat(tester, repository: fake);

      await tester.enterText(find.byType(TextField), 'Hi');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      await tester.pump();

      expect(find.byIcon(Icons.stop), findsOneWidget);
      expect(find.byIcon(Icons.send), findsNothing);

      await tester.tap(find.byIcon(Icons.stop));
      await tester.pump();
      await tester.pump();

      expect(find.byIcon(Icons.send), findsOneWidget);
      expect(find.byIcon(Icons.stop), findsNothing);
      expect(find.text('Partial'), findsOneWidget);

      fake.chunkGate!.complete();
      await tester.pumpAndSettle();

      expect(find.text('Partial'), findsOneWidget);
      expect(find.text('Partial rest'), findsNothing);
      expect(fake.sendStreamCancelled, isTrue);
    });
  });
}
