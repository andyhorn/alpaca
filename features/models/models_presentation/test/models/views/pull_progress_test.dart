import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:models_presentation/models_presentation.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  final themes = [('light', AppTheme.lightTheme), ('dark', AppTheme.darkTheme)];

  for (final (name, theme) in themes) {
    testWidgets('colours the pull card text per the design in $name', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: PullProgressView(
              pull: ActivePull.initial(
                modelName: 'llama3',
                startedAt: DateTime(2026, 11, 9),
              ),
            ),
          ),
        ),
      );

      final status = tester.widget<Text>(find.text('starting'));
      final title = tester.widget<Text>(find.text('Pulling llama3'));
      final brightness = theme.brightness;
      expect(status.style?.color, AppColors.getTextSecondaryColor(brightness));
      expect(status.style?.fontSize, theme.textTheme.bodySmall?.fontSize);
      expect(title.style?.color, AppColors.getTextPrimaryColor(brightness));
    });
  }

  testWidgets('a finishing pull says it is waiting for the list', (
    tester,
  ) async {
    final start = DateTime(2026, 12, 17);
    final pull = ActivePull.initial(modelName: 'llama3', startedAt: start)
        .withProgress(
          const PullProgress(status: 'downloading', total: 100, completed: 40),
          start,
        )
        .withProgress(
          const PullProgress(
            status: PullProgress.statusFinishing,
            total: 100,
            completed: 100,
          ),
          start.add(const Duration(seconds: 1)),
        );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PullProgressView(pull: pull)),
      ),
    );

    expect(
      find.text('Finishing: waiting for LM Studio to list the model'),
      findsOneWidget,
    );
    expect(find.text('100%'), findsOneWidget);
    expect(find.textContaining('left'), findsNothing);
  });
}
