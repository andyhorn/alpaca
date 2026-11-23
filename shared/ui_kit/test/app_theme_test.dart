import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

Future<void> _pump(WidgetTester tester, ThemeData theme, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('AppTheme', () {
    test('lightTheme uses Material 3 and the warm brown primary', () {
      final theme = AppTheme.lightTheme;

      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.primary, const Color(0xFF6B4F36));
    });

    test('darkTheme is dark and uses the lighter brown primary', () {
      final theme = AppTheme.darkTheme;

      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, const Color(0xFF9E7F62));
    });

    test('darkTheme uses the dark tertiary and error colours', () {
      final scheme = AppTheme.darkTheme.colorScheme;

      expect(scheme.tertiary, const Color(0xFFC87562));
      expect(scheme.error, const Color(0xFFEF5350));
      expect(scheme.errorContainer, const Color(0xFFB71C1C));
    });

    test('both themes apply the primary font family', () {
      expect(
        AppTheme.lightTheme.textTheme.bodyMedium?.fontFamily,
        AppFonts.primary,
      );
      expect(
        AppTheme.darkTheme.textTheme.bodyMedium?.fontFamily,
        AppFonts.primary,
      );
    });
  });

  group('scaffold', () {
    test('scaffold is the background colour, apart from the surface bar', () {
      expect(AppTheme.lightTheme.scaffoldBackgroundColor, AppColors.background);
      expect(
        AppTheme.darkTheme.scaffoldBackgroundColor,
        AppDarkColors.background,
      );
      expect(
        AppTheme.lightTheme.appBarTheme.backgroundColor,
        AppColors.surface,
      );
      expect(
        AppTheme.darkTheme.appBarTheme.backgroundColor,
        AppDarkColors.surface,
      );
    });
  });

  group('empty-state icon', () {
    test('is the brightness-matched textTertiary', () {
      expect(
        AppColors.getTextTertiaryColor(Brightness.light),
        AppColors.textTertiary,
      );
      expect(
        AppColors.getTextTertiaryColor(Brightness.dark),
        AppDarkColors.textTertiary,
      );
    });
  });

  group('outline colours', () {
    test('outline and outlineVariant are the border token', () {
      final light = AppTheme.lightTheme.colorScheme;
      final dark = AppTheme.darkTheme.colorScheme;

      expect(light.outline, AppColors.border);
      expect(light.outlineVariant, AppColors.border);
      expect(dark.outline, AppDarkColors.border);
      expect(dark.outlineVariant, AppDarkColors.border);
    });
  });

  group('card', () {
    test('fills with surface and drops the primary tint', () {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        expect(theme.cardTheme.color, theme.colorScheme.surface);
        expect(theme.cardTheme.surfaceTintColor, Colors.transparent);
      }
    });
  });

  group('extended floating action button', () {
    for (final entry in {
      'light': AppTheme.lightTheme,
      'dark': AppTheme.darkTheme,
    }.entries) {
      testWidgets('${entry.key} label fits inside its pill', (tester) async {
        await _pump(
          tester,
          entry.value,
          FloatingActionButton.extended(
            onPressed: () {},
            icon: const Icon(Icons.add),
            label: const Text('Add server'),
          ),
        );

        final fab = tester.getRect(find.byType(FloatingActionButton));
        final material = tester.widget<Material>(
          find.descendant(
            of: find.byType(FloatingActionButton),
            matching: find.byType(Material),
          ),
        );
        final painted = material.shape!.getOuterPath(Offset.zero & fab.size);
        final origin = fab.topLeft;
        final label = tester.getRect(find.text('Add server')).shift(-origin);
        final icon = tester.getRect(find.byIcon(Icons.add)).shift(-origin);

        expect(fab.height, lessThan(fab.width));
        for (final rect in [label, icon]) {
          expect(painted.contains(rect.topLeft), isTrue);
          expect(painted.contains(rect.bottomRight), isTrue);
        }
        expect(tester.takeException(), isNull);
      });
    }

    test('uses a pill shape in both themes', () {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        expect(theme.floatingActionButtonTheme.shape, const StadiumBorder());
      }
    });
  });

  group('AppButtonStyles.secondary', () {
    for (final entry in {
      'light': AppTheme.lightTheme,
      'dark': AppTheme.darkTheme,
    }.entries) {
      test('${entry.key} uses the tonal fill and border stroke', () {
        final scheme = entry.value.colorScheme;
        final style = AppButtonStyles.secondary(scheme);
        const states = <WidgetState>{};

        expect(
          style.backgroundColor?.resolve(states),
          scheme.secondaryContainer,
        );
        expect(
          style.foregroundColor?.resolve(states),
          scheme.onSecondaryContainer,
        );
        expect(style.side?.resolve(states)?.color, scheme.outline);
      });
    }

    test('leaves the primary FilledButton theme on the primary colour', () {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        expect(
          theme.filledButtonTheme.style?.backgroundColor?.resolve({}),
          theme.colorScheme.primary,
        );
      }
    });

    test('colours icons by role like the design', () {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        final brightness = theme.brightness;
        final primary = AppColors.getTextPrimaryColor(brightness);
        final secondary = AppColors.getTextSecondaryColor(brightness);
        expect(theme.appBarTheme.iconTheme?.color, primary);
        expect(theme.appBarTheme.actionsIconTheme?.color, secondary);
        expect(theme.iconTheme.color, secondary);
        expect(theme.listTileTheme.iconColor, secondary);
        expect(
          theme.iconButtonTheme.style?.foregroundColor?.resolve({}),
          secondary,
        );
      }
    });

    test('uses the design text tokens for the scheme text colours', () {
      expect(
        AppTheme.lightTheme.colorScheme.onSurface,
        AppColors.getTextPrimaryColor(Brightness.light),
      );
      expect(
        AppTheme.lightTheme.colorScheme.onSurfaceVariant,
        AppColors.getTextSecondaryColor(Brightness.light),
      );
      expect(
        AppTheme.darkTheme.colorScheme.onSurface,
        AppColors.getTextPrimaryColor(Brightness.dark),
      );
      expect(
        AppTheme.darkTheme.colorScheme.onSurfaceVariant,
        AppColors.getTextSecondaryColor(Brightness.dark),
      );
    });

    test('sets button labels and field labels to the design sizes', () {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        final textButton = theme.textButtonTheme.style?.textStyle?.resolve({});
        final filled = theme.filledButtonTheme.style?.textStyle?.resolve({});
        expect(textButton?.fontSize, 16);
        expect(textButton?.fontWeight, FontWeight.w500);
        expect(filled?.fontSize, 16);
        // A floating label shrinks to 75%, which is the design's 12.
        expect(theme.inputDecorationTheme.labelStyle?.fontSize, 16);
        expect(theme.inputDecorationTheme.helperStyle?.fontSize, 14);
      }
    });

    test('draws dialogs on the surface colour with the design scrim', () {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        final dialog = theme.dialogTheme;
        expect(dialog.backgroundColor, theme.colorScheme.surface);
        expect(dialog.surfaceTintColor, Colors.transparent);
        expect(dialog.barrierColor?.a, closeTo(0.45, 0.01));
      }
      expect(
        AppTheme.lightTheme.dialogTheme.barrierColor?.withValues(alpha: 1),
        AppColors.textPrimary,
      );
    });
  });

  group('snack bar colours', () {
    test('pin the inverse tokens in both themes', () {
      final light = AppTheme.lightTheme.colorScheme;
      final dark = AppTheme.darkTheme.colorScheme;

      expect(light.inverseSurface, AppColors.inverseSurface);
      expect(light.onInverseSurface, AppColors.onInverseSurface);
      expect(light.inversePrimary, AppColors.inversePrimary);
      expect(dark.inverseSurface, AppDarkColors.inverseSurface);
      expect(dark.onInverseSurface, AppDarkColors.onInverseSurface);
      expect(dark.inversePrimary, AppDarkColors.inversePrimary);
    });
  });
}
