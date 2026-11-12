import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/src/chat/views/message_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  const size = Size(390, 844);

  Future<void> pumpBubbles(WidgetTester tester, ThemeData theme) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Column(
            children: [
              MessageBubble(
                message: Message(role: Role.user, content: 'user text'),
              ),
              MessageBubble(
                message: Message(role: Role.assistant, content: 'reply text'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration decorationOf(WidgetTester tester, String text) {
    final container = tester.widget<Container>(
      find
          .ancestor(of: find.text(text), matching: find.byType(Container))
          .first,
    );
    return container.decoration! as BoxDecoration;
  }

  for (final (name, theme, textPrimary) in [
    ('light', AppTheme.lightTheme, AppNeutralColors.textPrimary),
    ('dark', AppTheme.darkTheme, AppDarkColors.textPrimary),
  ]) {
    group('$name theme', () {
      testWidgets('user bubble is primaryContainer, right-aligned, no stroke', (
        tester,
      ) async {
        await pumpBubbles(tester, theme);
        final decoration = decorationOf(tester, 'user text');

        expect(decoration.color, theme.colorScheme.primaryContainer);
        expect(decoration.border, isNull);
        expect(
          tester.getCenter(find.text('user text')).dx,
          greaterThan(size.width / 2),
        );
      });

      testWidgets('assistant bubble is surface with a border stroke, left', (
        tester,
      ) async {
        await pumpBubbles(tester, theme);
        final decoration = decorationOf(tester, 'reply text');

        expect(decoration.color, theme.colorScheme.surface);
        expect(
          (decoration.border! as Border).top.color,
          theme.colorScheme.outline,
        );
        expect(
          tester.getCenter(find.text('reply text')).dx,
          lessThan(size.width / 2),
        );
      });

      testWidgets('text uses the role foreground colours', (tester) async {
        await pumpBubbles(tester, theme);
        Color? colorOf(String text) {
          final widget = tester.widget<Text>(find.text(text));
          return (widget.style ?? widget.textSpan?.style)?.color;
        }

        expect(colorOf('user text'), theme.colorScheme.onPrimaryContainer);
        expect(colorOf('reply text'), textPrimary);
      });
    });
  }

  group('markdown', () {
    Future<void> pumpMessage(WidgetTester tester, Message message) {
      return tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: MessageBubble(message: message)),
        ),
      );
    }

    testWidgets('renders assistant markdown without raw syntax', (
      tester,
    ) async {
      await pumpMessage(
        tester,
        Message(role: Role.assistant, content: 'A **bold** word'),
      );

      expect(find.text('A bold word', findRichText: true), findsOneWidget);
      expect(find.textContaining('**', findRichText: true), findsNothing);
    });

    testWidgets('renders user markdown too', (tester) async {
      await pumpMessage(
        tester,
        Message(role: Role.user, content: 'A **bold** word'),
      );

      expect(find.text('A bold word', findRichText: true), findsOneWidget);
    });
  });
}
