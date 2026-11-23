import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

double _channel(double value) {
  return value <= 0.03928
      ? value / 12.92
      : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
}

double _luminance(Color color) {
  return 0.2126 * _channel(color.r) +
      0.7152 * _channel(color.g) +
      0.0722 * _channel(color.b);
}

double contrastRatio(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  const aa = 4.5;

  void expectAa(String name, Color foreground, Color background) {
    test(name, () {
      expect(contrastRatio(foreground, background), greaterThanOrEqualTo(aa));
    });
  }

  group('light palette contrast', () {
    final texts = {
      'textPrimary': AppColors.textPrimary,
      'textSecondary': AppColors.textSecondary,
      'textTertiary': AppColors.textTertiary,
    };
    final backgrounds = {
      'surface': AppColors.surface,
      'background': AppColors.background,
    };

    for (final text in texts.entries) {
      for (final background in backgrounds.entries) {
        expectAa(
          '${text.key} on ${background.key}',
          text.value,
          background.value,
        );
      }
    }

    expectAa('onPrimary on primary', AppColors.onPrimary, AppColors.primary);
    expectAa(
      'onSecondaryContainer on secondaryContainer',
      AppColors.onSecondaryContainer,
      AppColors.secondaryContainer,
    );
  });

  group('dark palette contrast', () {
    final texts = {
      'textPrimary': AppDarkColors.textPrimary,
      'textSecondary': AppDarkColors.textSecondary,
      'textTertiary': AppDarkColors.textTertiary,
    };
    final backgrounds = {
      'surface': AppDarkColors.surface,
      'background': AppDarkColors.background,
      'primaryContainer': AppDarkColors.primaryContainer,
    };

    for (final text in texts.entries) {
      for (final background in backgrounds.entries) {
        expectAa(
          '${text.key} on ${background.key}',
          text.value,
          background.value,
        );
      }
    }

    expectAa(
      'onPrimary on primary',
      AppDarkColors.onPrimary,
      AppDarkColors.primary,
    );
    expectAa(
      'onSecondaryContainer on secondaryContainer',
      AppDarkColors.onSecondaryContainer,
      AppDarkColors.secondaryContainer,
    );
  });

  group('theme wiring', () {
    test('dark button foreground is the dark onPrimary', () {
      final theme = AppTheme.darkTheme;

      expect(theme.colorScheme.onPrimary, AppDarkColors.onPrimary);
      expect(
        theme.floatingActionButtonTheme.foregroundColor,
        AppDarkColors.onPrimary,
      );
    });
  });

  group('input hint', () {
    test('light hint is textSecondary and passes AA on the input fill', () {
      final decoration = AppTheme.lightTheme.inputDecorationTheme;

      expect(decoration.hintStyle?.color, AppColors.textSecondary);
      expect(
        contrastRatio(decoration.hintStyle!.color!, decoration.fillColor!),
        greaterThanOrEqualTo(aa),
      );
    });

    test('dark hint is textTertiary and passes AA on the input fill', () {
      final decoration = AppTheme.darkTheme.inputDecorationTheme;

      expect(decoration.hintStyle?.color, AppDarkColors.textTertiary);
      expect(
        contrastRatio(decoration.hintStyle!.color!, decoration.fillColor!),
        greaterThanOrEqualTo(aa),
      );
    });
  });

  group('snack bar contrast', () {
    final palettes = {
      'light': (
        AppColors.inverseSurface,
        AppColors.onInverseSurface,
        AppColors.inversePrimary,
      ),
      'dark': (
        AppDarkColors.inverseSurface,
        AppDarkColors.onInverseSurface,
        AppDarkColors.inversePrimary,
      ),
    };
    for (final MapEntry(key: name, value: (surface, text, action))
        in palettes.entries) {
      expectAa('$name onInverseSurface on inverseSurface', text, surface);
      expectAa('$name inversePrimary on inverseSurface', action, surface);
    }
  });
}
