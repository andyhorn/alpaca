import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:models_presentation/src/models/views/model_card.dart';
import 'package:models_presentation/src/models/views/model_pull_bar.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/fake_model_repository.dart';

void main() {
  final themes = [('light', AppTheme.lightTheme), ('dark', AppTheme.darkTheme)];

  Future<void> pumpCard(
    WidgetTester tester,
    ThemeData theme, {
    Model? model,
    bool withInstance = false,
  }) async {
    final base = model ?? testModel('llama3.2:3b');
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: SizedBox(
            width: 358,
            child: ModelCard(
              model: withInstance
                  ? Model(
                      name: base.name,
                      model: base.model,
                      size: base.size,
                      details: base.details,
                      maxContextLength: 131072,
                      instances: const [
                        ModelInstance(id: 'llama3.2:3b', contextLength: 4096),
                      ],
                    )
                  : base,
              onDelete: () {},
              onLoad: () {},
              onUnload: (_) {},
              onChangeContext: (_) {},
            ),
          ),
        ),
      ),
    );
  }

  Color? colorOf(WidgetTester tester, Pattern text) =>
      tester.widget<Text>(find.textContaining(text)).style?.color;

  for (final (name, theme) in themes) {
    group('in the $name theme', () {
      testWidgets(
        'draws title, subtitle, details and meta in their text tokens',
        (tester) async {
          await pumpCard(tester, theme);

          // Title should be readable format (family + parameterSize) when no display name
          expect(
            colorOf(tester, 'Llama 8B'),
            AppColors.getTextPrimaryColor(theme.brightness),
          );
          // Subtitle should be model ID + quantization
          expect(
            colorOf(tester, 'llama3.2:3b · UD-Q4_K_M'),
            AppColors.getTextSecondaryColor(theme.brightness),
          );
          // Details line (family · parameterSize · quantization) should still be visible
          expect(
            colorOf(tester, 'llama · 8B · Q4_K_M'),
            AppColors.getTextSecondaryColor(theme.brightness),
          );
          expect(
            colorOf(tester, '4.0 GB · updated'),
            AppColors.getTextTertiaryColor(theme.brightness),
          );
        },
      );

      testWidgets('draws the loaded row in the primary colour', (tester) async {
        await pumpCard(tester, theme, withInstance: true);

        expect(
          colorOf(tester, 'Loaded · 4,096 of 131,072'),
          theme.colorScheme.primary,
        );
      });
    });
  }

  testWidgets('meets the tap target guideline on the card and its row', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpCard(tester, AppTheme.lightTheme);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    await pumpCard(tester, AppTheme.lightTheme, withInstance: true);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });

  for (final (name, theme) in themes) {
    testWidgets('pull bar is unfilled with an outline stroke in $name', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(body: ModelPullBar(enabled: true, onPull: (_) {})),
        ),
      );

      final decoration = tester
          .widget<TextField>(find.byKey(const Key('pull-name-field')))
          .decoration!;
      final enabled = decoration.enabledBorder! as OutlineInputBorder;
      final focused = decoration.focusedBorder! as OutlineInputBorder;

      expect(decoration.filled, isFalse);
      expect(enabled.borderSide.color, theme.colorScheme.outline);
      expect(enabled.borderRadius, AppShapes.radiusSm2Border);
      expect(focused.borderSide.color, theme.colorScheme.primary);
    });
  }

  testWidgets('adds no vertical padding beyond the card padding', (
    tester,
  ) async {
    await pumpCard(tester, AppTheme.lightTheme);

    final cardTop = tester.getTopLeft(find.byType(Card)).dy;
    final iconTop = tester.getTopLeft(find.byIcon(Icons.memory_outlined)).dy;
    expect(iconTop - cardTop, AppSpacing.md);
  });
}
