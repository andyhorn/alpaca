import 'package:chat_presentation/src/chat/views/chat_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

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
}
