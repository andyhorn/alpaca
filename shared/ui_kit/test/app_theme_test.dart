import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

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
}
