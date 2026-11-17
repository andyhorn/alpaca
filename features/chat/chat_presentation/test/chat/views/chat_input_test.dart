import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

const _allCommands = SlashCommandContext(
  canNewChat: true,
  canClear: true,
  canRename: true,
);

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.lightTheme),
    ('dark', AppTheme.darkTheme),
  ]) {
    testWidgets('is unfilled with an outline stroke in the $name theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(body: ChatInput(enabled: true, onSubmitted: (_) {})),
        ),
      );

      final decoration = tester
          .widget<TextField>(find.byType(TextField))
          .decoration!;
      final enabled = decoration.enabledBorder! as OutlineInputBorder;
      final focused = decoration.focusedBorder! as OutlineInputBorder;

      expect(decoration.filled, isFalse);
      expect(enabled.borderSide.color, theme.colorScheme.outline);
      expect(enabled.borderRadius, AppShapes.radiusSm2Border);
      expect(focused.borderSide.color, theme.colorScheme.primary);
    });

    testWidgets('draws the send arrow in onPrimary in the $name theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(body: ChatInput(enabled: true, onSubmitted: (_) {})),
        ),
      );

      final style = tester.widget<IconButton>(find.byType(IconButton)).style!;
      expect(style.foregroundColor?.resolve({}), theme.colorScheme.onPrimary);
      expect(
        style.foregroundColor?.resolve({WidgetState.disabled}),
        AppColors.getTextMutedColor(theme.brightness),
      );
    });
  }

  group('slash commands', () {
    late List<String> sent;
    late List<ActionCommand> actions;
    late List<String> renames;

    setUp(() {
      sent = [];
      actions = [];
      renames = [];
    });

    Future<void> pumpInput(
      WidgetTester tester, {
      SlashCommandContext commandContext = _allCommands,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ChatInput(
                enabled: true,
                onSubmitted: sent.add,
                commandContext: commandContext,
                onAction: actions.add,
                onRename: renames.add,
              ),
            ),
          ),
        ),
      );
    }

    TextEditingController controller(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).controller!;

    FocusNode focusNode(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).focusNode!;

    Finder picker() => find.byType(SlashCommandPicker);

    bool isHighlighted(WidgetTester tester, String row) {
      final semantics = tester.widget<Semantics>(
        find.ancestor(
          of: find.text(row),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.selected != null,
          ),
        ),
      );
      return semantics.properties.selected!;
    }

    testWidgets('opens on "/" with every available command', (tester) async {
      await pumpInput(tester);

      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();

      expect(picker(), findsOneWidget);
      expect(find.text('/summarize'), findsOneWidget);
      expect(find.text('/rename'), findsOneWidget);
      expect(find.text('/clear'), findsOneWidget);
      expect(isHighlighted(tester, '/summarize'), isTrue);
    });

    testWidgets('stays closed when "/" is not the first character', (
      tester,
    ) async {
      await pumpInput(tester);

      await tester.enterText(find.byType(TextField), ' /su');
      await tester.pump();

      expect(picker(), findsNothing);
    });

    testWidgets('filters by prefix as the user types', (tester) async {
      await pumpInput(tester);

      await tester.enterText(find.byType(TextField), '/RE');
      await tester.pump();

      expect(find.text('/rename'), findsOneWidget);
      expect(find.text('/summarize'), findsNothing);
    });

    testWidgets('Down then Enter selects the highlighted template', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(isHighlighted(tester, '/explain'), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      const prompt =
          'Explain this step by step, assuming little background:\n\n';
      expect(controller(tester).text, prompt);
      expect(
        controller(tester).selection,
        const TextSelection.collapsed(offset: prompt.length),
      );
      expect(picker(), findsNothing);
      expect(sent, isEmpty);
    });

    testWidgets('Up wraps from the first row to the last', (tester) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();

      expect(isHighlighted(tester, '/clear'), isTrue);
    });

    testWidgets('Tab selects the highlighted command', (tester) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/fi');
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      expect(
        controller(tester).text,
        'Fix grammar and spelling, keep the meaning and tone:\n\n',
      );
    });

    testWidgets('Esc closes the picker until the "/" is gone', (tester) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/s');
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(picker(), findsNothing);

      await tester.enterText(find.byType(TextField), '/su');
      await tester.pump();
      expect(picker(), findsNothing);

      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      await tester.enterText(find.byType(TextField), '/su');
      await tester.pump();
      expect(picker(), findsOneWidget);
    });

    testWidgets('Enter with no match sends the text as a message', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/etc/hosts');
      await tester.pump();
      expect(picker(), findsNothing);

      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(sent, ['/etc/hosts']);
    });

    testWidgets('selecting an action clears the input and calls onAction', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/cl');
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(controller(tester).text, isEmpty);
      expect(actions.single.action, SlashCommandAction.clear);
      expect(sent, isEmpty);
    });

    testWidgets('selecting /rename leaves "/rename " and closes the picker', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/ren');
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(controller(tester).text, '/rename ');
      expect(picker(), findsNothing);
    });

    testWidgets('"/rename x" then Enter renames and sends nothing', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/rename x');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(renames, ['x']);
      expect(sent, isEmpty);
      expect(controller(tester).text, isEmpty);
    });

    testWidgets('"/rename " alone does nothing and keeps the input', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/rename ');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(renames, isEmpty);
      expect(sent, isEmpty);
      expect(controller(tester).text, '/rename ');
    });

    testWidgets('a multi-line rename collapses newlines to spaces', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/rename a\nb');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(renames, ['a b']);
    });

    testWidgets('a leading space sends "/rename" text as a message', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), ' /rename x');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(renames, isEmpty);
      expect(sent, ['/rename x']);
    });

    testWidgets('"/rename x" sends as a message when renaming is off', (
      tester,
    ) async {
      await pumpInput(tester, commandContext: const SlashCommandContext());
      await tester.enterText(find.byType(TextField), '/rename x');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(renames, isEmpty);
      expect(sent, ['/rename x']);
    });

    testWidgets('a mouse click on a row selects it and keeps focus', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();

      await tester.tap(find.text('/fix'), kind: PointerDeviceKind.mouse);
      await tester.pump();

      expect(
        controller(tester).text,
        'Fix grammar and spelling, keep the meaning and tone:\n\n',
      );
      expect(focusNode(tester).hasFocus, isTrue);
    });

    testWidgets('a touch on a row selects it and keeps focus', (tester) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();

      await tester.tap(find.text('/translate'));
      await tester.pump();

      expect(
        controller(tester).text,
        'Translate the following into English (or name a language):\n\n',
      );
      expect(focusNode(tester).hasFocus, isTrue);
    });

    testWidgets('hovering a row moves the highlight', (tester) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.text('/new')));
      await tester.pump();

      expect(isHighlighted(tester, '/new'), isTrue);
      expect(isHighlighted(tester, '/summarize'), isFalse);
    });

    testWidgets('the send action selects while the picker is open', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/su');
      await tester.pump();

      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(controller(tester).text, 'Summarize the following concisely:\n\n');
      expect(sent, isEmpty);
      expect(focusNode(tester).hasFocus, isTrue);
    });

    testWidgets('text still being composed does not update the picker', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.showKeyboard(find.byType(TextField));
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '/',
          selection: TextSelection.collapsed(offset: 1),
          composing: TextRange(start: 0, end: 1),
        ),
      );
      await tester.pump();

      expect(picker(), findsNothing);

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '/',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      await tester.pump();

      expect(picker(), findsOneWidget);
    });

    testWidgets('closes when the field loses focus', (tester) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();

      focusNode(tester).unfocus();
      await tester.pump();

      expect(picker(), findsNothing);
    });

    testWidgets('hides a command when its context flag turns off', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();
      expect(find.text('/clear'), findsOneWidget);

      await pumpInput(
        tester,
        commandContext: const SlashCommandContext(canRename: true),
      );
      await tester.pump();

      expect(find.text('/clear'), findsNothing);
      expect(find.text('/new'), findsNothing);
      expect(find.text('/summarize'), findsOneWidget);
    });
    testWidgets('the Send button selects while the picker is open', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/cl');
      await tester.pump();

      await tester.tap(find.byTooltip('Send'));
      await tester.pump();

      expect(actions.single.action, SlashCommandAction.clear);
      expect(sent, isEmpty);
    });

    for (final platform in [TargetPlatform.android, TargetPlatform.macOS]) {
      testWidgets('a mouse click on Send selects while the picker is open '
          '(${platform.name})', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await pumpInput(tester);
        await tester.enterText(find.byType(TextField), '/cl');
        await tester.pump();

        await tester.tap(find.byTooltip('Send'), kind: PointerDeviceKind.mouse);
        await tester.pump();

        expect(actions.single.action, SlashCommandAction.clear);
        expect(sent, isEmpty);
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('numpad Enter selects the highlighted command', (tester) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/su');
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
      await tester.pump();

      expect(controller(tester).text, 'Summarize the following concisely:\n\n');
    });

    testWidgets('a held Enter does not select a command', (tester) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/su');
      await tester.pump();

      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(controller(tester).text, '/su');
      expect(picker(), findsOneWidget);
    });

    testWidgets('the highlight returns to the first row when matches change', (
      tester,
    ) async {
      await pumpInput(tester);
      await tester.enterText(find.byType(TextField), '/');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(isHighlighted(tester, '/translate'), isTrue);

      await tester.enterText(find.byType(TextField), '/r');
      await tester.pump();

      expect(isHighlighted(tester, '/rename'), isTrue);
    });

    testWidgets('"/rename x" sends as a message without an onRename handler', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatInput(
              enabled: true,
              onSubmitted: sent.add,
              commandContext: _allCommands,
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '/rename x');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(sent, ['/rename x']);
    });
  });

  group('stop button', () {
    late List<String> sent;
    late int stops;

    setUp(() {
      sent = [];
      stops = 0;
    });

    Future<void> pumpInput(
      WidgetTester tester, {
      bool enabled = true,
      bool isSending = false,
    }) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatInput(
              enabled: enabled,
              isSending: isSending,
              onSubmitted: sent.add,
              onStop: () => stops++,
            ),
          ),
        ),
      );
    }

    testWidgets('shows Send when idle', (tester) async {
      await pumpInput(tester);

      expect(find.byIcon(Icons.send), findsOneWidget);
      expect(find.byIcon(Icons.stop), findsNothing);
      expect(find.byTooltip('Send'), findsOneWidget);
    });

    testWidgets('shows an enabled Stop while sending', (tester) async {
      await pumpInput(tester, enabled: false, isSending: true);

      expect(find.byIcon(Icons.stop), findsOneWidget);
      expect(find.byIcon(Icons.send), findsNothing);
      expect(find.byTooltip('Stop'), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNotNull,
      );
    });

    testWidgets('labels the Stop button for assistive technology', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpInput(tester, enabled: false, isSending: true);

      final semantics = tester.getSemantics(find.byType(IconButton));
      expect(semantics.tooltip, 'Stop');
      handle.dispose();
    });

    testWidgets('tapping Stop calls onStop and sends nothing', (tester) async {
      await pumpInput(tester, enabled: false, isSending: true);

      await tester.tap(find.byType(IconButton));
      await tester.pump();

      expect(stops, 1);
      expect(sent, isEmpty);
    });

    testWidgets('Enter in the field does not stop', (tester) async {
      await pumpInput(tester, enabled: false, isSending: true);

      await tester.enterText(find.byType(TextField), 'next');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(stops, 0);
      expect(sent, isEmpty);
    });

    testWidgets('the field stays typeable while sending', (tester) async {
      await pumpInput(tester, enabled: false, isSending: true);

      await tester.enterText(find.byType(TextField), 'next');

      expect(find.text('next'), findsOneWidget);
    });

    testWidgets('Send is disabled without a model', (tester) async {
      await pumpInput(tester, enabled: false);

      expect(find.byIcon(Icons.send), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNull,
      );
    });
  });
}
