import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_chat_repository.dart';

void main() {
  Future<FakeChatRepository> pumpChat(
    WidgetTester tester, {
    FakeChatRepository? repository,
  }) async {
    final fake =
        repository ??
        FakeChatRepository(
          models: [testModel('llama3'), testModel('mistral')],
          storedModel: 'llama3',
        );
    await tester.pumpWidget(MaterialApp(home: ChatScreen(repository: fake)));
    await tester.pumpAndSettle();
    return fake;
  }

  testWidgets('shows the empty state once models load', (tester) async {
    await pumpChat(tester);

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

  testWidgets('renders thinking as a collapsible section that starts expanded'
      ' when the turn has no answer text', (tester) async {
    final repository = FakeChatRepository(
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
    expect(find.text('Working it out.'), findsOneWidget);

    await tester.tap(find.text('Thought process'));
    await tester.pumpAndSettle();

    expect(find.text('Working it out.'), findsNothing);
  });

  testWidgets('sends a message and renders the streamed reply', (tester) async {
    final fake = await pumpChat(tester);

    await tester.enterText(find.byType(TextField), 'Hi');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    expect(find.text('Hi'), findsOneWidget);
    expect(find.text('Hello there'), findsOneWidget);
    expect(fake.sendCalls.single.message, 'Hi');
    expect(fake.sendCalls.single.modelName, 'llama3');
  });

  testWidgets('clears the conversation', (tester) async {
    await pumpChat(tester);

    await tester.enterText(find.byType(TextField), 'Hi');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Hello there'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear chat'));
    await tester.pumpAndSettle();

    expect(find.text('Hello there'), findsNothing);
    expect(find.text('Start a conversation'), findsOneWidget);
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

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('mistral').last);
    await tester.pumpAndSettle();

    expect(fake.storedModel, 'mistral');
  });
}
