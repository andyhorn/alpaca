import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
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
              onCancel: () {},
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
}
