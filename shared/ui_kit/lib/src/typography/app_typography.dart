/// App typography definitions based on the Alpaca Design System.
/// 
/// This file defines the complete type scale and text styles for the application.
/// 
/// Usage:
/// ```dart
/// Text(
///   'Hello World',
///   style: AppTypography.heading1,
/// )
/// ```
library;

import 'package:material_ui/material_ui.dart';

/// Font families used in the app
class AppFonts {
  // Fonts declared in this package's pubspec are registered under the
  // `packages/ui_kit/` prefix, which is what the consuming app must request.
  static const String primary = 'packages/ui_kit/Figtree';
  static const String secondary = primary;
  static const String mono = 'packages/ui_kit/GeistMono';
  static const String fallback = 'Inter';
  
  /// Font family list for TextStyle
  static const List<String> fontFamily = [
    primary,
    fallback,
    '-apple-system',
    'BlinkMacSystemFont',
    'Segoe UI',
    'Roboto',
    'Oxygen',
    'Ubuntu',
    'Cantarell',
    'sans-serif',
  ];
  
  /// Monospace font family list
  static const List<String> monoFontFamily = [
    mono,
    'Courier New',
    'Courier',
    'monospace',
  ];
}

/// Font weights
class AppFontWeights {
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight bold = FontWeight.w700;
}

/// Font sizes (in logical pixels)
class AppFontSizes {
  // Display
  static const double displayLarge = 57;
  static const double displayMedium = 45;
  static const double displaySmall = 36;
  
  // Headline
  static const double headlineLarge = 32;
  static const double headlineMedium = 28;
  static const double headlineSmall = 24;
  
  // Title
  static const double titleLarge = 22;
  static const double titleMedium = 18;
  static const double titleSmall = 16;
  
  // Body
  static const double bodyLarge = 18;
  static const double bodyMedium = 16;
  static const double bodySmall = 14;
  
  // Label
  static const double labelLarge = 16;
  static const double labelMedium = 14;
  static const double labelSmall = 12;
  
  // Code
  static const double code = 14;
}

/// Line heights
class AppLineHeights {
  static const double displayLarge = 64;
  static const double displayMedium = 52;
  static const double displaySmall = 44;
  static const double headlineLarge = 40;
  static const double headlineMedium = 36;
  static const double headlineSmall = 32;
  static const double titleLarge = 28;
  static const double titleMedium = 24;
  static const double titleSmall = 24;
  static const double bodyLarge = 28;
  static const double bodyMedium = 24;
  static const double bodySmall = 20;
  static const double labelLarge = 24;
  static const double labelMedium = 20;
  static const double labelSmall = 16;
  static const double code = 20;
}

/// Letter spacing
class AppLetterSpacing {
  static const double displayLarge = -0.25;
  static const double displayMedium = 0;
  static const double displaySmall = 0;
  static const double headlineLarge = 0;
  static const double headlineMedium = 0;
  static const double headlineSmall = 0;
  static const double titleLarge = 0;
  static const double titleMedium = 0.15;
  static const double titleSmall = 0.1;
  static const double bodyLarge = 0.5;
  static const double bodyMedium = 0.25;
  static const double bodySmall = 0.25;
  static const double labelLarge = 0.1;
  static const double labelMedium = 0.5;
  static const double labelSmall = 0.4;
  static const double code = 0;
}

/// Text styles for light theme
class AppTypography {
  // Display
  static const TextStyle displayLarge = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.displayLarge,
    fontWeight: AppFontWeights.bold,
    height: AppLineHeights.displayLarge / AppFontSizes.displayLarge,
    letterSpacing: AppLetterSpacing.displayLarge,
  );
  
  static const TextStyle displayMedium = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.displayMedium,
    fontWeight: AppFontWeights.bold,
    height: AppLineHeights.displayMedium / AppFontSizes.displayMedium,
    letterSpacing: AppLetterSpacing.displayMedium,
  );
  
  static const TextStyle displaySmall = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.displaySmall,
    fontWeight: AppFontWeights.bold,
    height: AppLineHeights.displaySmall / AppFontSizes.displaySmall,
    letterSpacing: AppLetterSpacing.displaySmall,
  );
  
  // Headline
  static const TextStyle headlineLarge = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.headlineLarge,
    fontWeight: AppFontWeights.bold,
    height: AppLineHeights.headlineLarge / AppFontSizes.headlineLarge,
    letterSpacing: AppLetterSpacing.headlineLarge,
  );
  
  static const TextStyle headlineMedium = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.headlineMedium,
    fontWeight: AppFontWeights.bold,
    height: AppLineHeights.headlineMedium / AppFontSizes.headlineMedium,
    letterSpacing: AppLetterSpacing.headlineMedium,
  );
  
  static const TextStyle headlineSmall = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.headlineSmall,
    fontWeight: AppFontWeights.bold,
    height: AppLineHeights.headlineSmall / AppFontSizes.headlineSmall,
    letterSpacing: AppLetterSpacing.headlineSmall,
  );
  
  // Title
  static const TextStyle titleLarge = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.titleLarge,
    fontWeight: AppFontWeights.bold,
    height: AppLineHeights.titleLarge / AppFontSizes.titleLarge,
    letterSpacing: AppLetterSpacing.titleLarge,
  );
  
  static const TextStyle titleMedium = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.titleMedium,
    fontWeight: AppFontWeights.medium,
    height: AppLineHeights.titleMedium / AppFontSizes.titleMedium,
    letterSpacing: AppLetterSpacing.titleMedium,
  );
  
  static const TextStyle titleSmall = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.titleSmall,
    fontWeight: AppFontWeights.medium,
    height: AppLineHeights.titleSmall / AppFontSizes.titleSmall,
    letterSpacing: AppLetterSpacing.titleSmall,
  );
  
  // Body
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.bodyLarge,
    fontWeight: AppFontWeights.regular,
    height: AppLineHeights.bodyLarge / AppFontSizes.bodyLarge,
    letterSpacing: AppLetterSpacing.bodyLarge,
  );
  
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.bodyMedium,
    fontWeight: AppFontWeights.regular,
    height: AppLineHeights.bodyMedium / AppFontSizes.bodyMedium,
    letterSpacing: AppLetterSpacing.bodyMedium,
  );
  
  static const TextStyle bodySmall = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.bodySmall,
    fontWeight: AppFontWeights.regular,
    height: AppLineHeights.bodySmall / AppFontSizes.bodySmall,
    letterSpacing: AppLetterSpacing.bodySmall,
  );
  
  // Label
  static const TextStyle labelLarge = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.labelLarge,
    fontWeight: AppFontWeights.medium,
    height: AppLineHeights.labelLarge / AppFontSizes.labelLarge,
    letterSpacing: AppLetterSpacing.labelLarge,
  );
  
  static const TextStyle labelMedium = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.labelMedium,
    fontWeight: AppFontWeights.medium,
    height: AppLineHeights.labelMedium / AppFontSizes.labelMedium,
    letterSpacing: AppLetterSpacing.labelMedium,
  );
  
  static const TextStyle labelSmall = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.labelSmall,
    fontWeight: AppFontWeights.medium,
    height: AppLineHeights.labelSmall / AppFontSizes.labelSmall,
    letterSpacing: AppLetterSpacing.labelSmall,
  );
  
  // Code
  static const TextStyle code = TextStyle(
    fontFamily: AppFonts.mono,
    fontSize: AppFontSizes.code,
    fontWeight: AppFontWeights.regular,
    height: AppLineHeights.code / AppFontSizes.code,
    letterSpacing: AppLetterSpacing.code,
  );
  
  // Code block (with background)
  static TextStyle get codeBlock {
    return code.copyWith(
      backgroundColor: const Color(0xFFE8E0D8),
    );
  }
  
  // Semantic text styles with colors
  static TextStyle get body => bodyMedium;
  static TextStyle get bodySecondary => bodyMedium.copyWith(
    color: const Color(0xFF4A4A4A),
  );
  static TextStyle get bodySmallMuted => bodySmall.copyWith(
    color: const Color(0xFFA0A0A0),
  );
  
  // Chat message styles
  static const TextStyle chatMessageUser = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.bodyMedium,
    fontWeight: AppFontWeights.regular,
    height: AppLineHeights.bodyMedium / AppFontSizes.bodyMedium,
    letterSpacing: AppLetterSpacing.bodyMedium,
    color: Color(0xFF2B180C),
  );
  
  static const TextStyle chatMessageAssistant = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.bodyMedium,
    fontWeight: AppFontWeights.regular,
    height: AppLineHeights.bodyMedium / AppFontSizes.bodyMedium,
    letterSpacing: AppLetterSpacing.bodyMedium,
    color: Color(0xFF4A3424),
  );
  
  // Role labels
  static const TextStyle roleLabel = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.labelSmall,
    fontWeight: AppFontWeights.medium,
    height: AppLineHeights.labelSmall / AppFontSizes.labelSmall,
    letterSpacing: AppLetterSpacing.labelSmall,
  );
}

/// Text styles for dark theme
class AppDarkTypography {
  // Display
  static const TextStyle displayLarge = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.displayLarge,
    fontWeight: AppFontWeights.bold,
    height: AppLineHeights.displayLarge / AppFontSizes.displayLarge,
    letterSpacing: AppLetterSpacing.displayLarge,
    color: Color(0xFFE8D5C4),
  );
  
  // Headline
  static const TextStyle headlineLarge = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.headlineLarge,
    fontWeight: AppFontWeights.bold,
    height: AppLineHeights.headlineLarge / AppFontSizes.headlineLarge,
    letterSpacing: AppLetterSpacing.headlineLarge,
    color: Color(0xFFE8D5C4),
  );
  
  // Body
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.bodyMedium,
    fontWeight: AppFontWeights.regular,
    height: AppLineHeights.bodyMedium / AppFontSizes.bodyMedium,
    letterSpacing: AppLetterSpacing.bodyMedium,
    color: Color(0xFFE8D5C4),
  );
  
  // Chat message styles for dark theme
  static const TextStyle chatMessageUser = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.bodyMedium,
    fontWeight: AppFontWeights.regular,
    height: AppLineHeights.bodyMedium / AppFontSizes.bodyMedium,
    letterSpacing: AppLetterSpacing.bodyMedium,
    color: Color(0xFF2B180C),
  );
  
  static const TextStyle chatMessageAssistant = TextStyle(
    fontFamily: AppFonts.primary,
    fontSize: AppFontSizes.bodyMedium,
    fontWeight: AppFontWeights.regular,
    height: AppLineHeights.bodyMedium / AppFontSizes.bodyMedium,
    letterSpacing: AppLetterSpacing.bodyMedium,
    color: Color(0xFFC8B8A8),
  );
}

/// Helper to get typography based on theme
class AppThemeTypography {
  static TextStyle get displayLarge => AppTypography.displayLarge;
  static TextStyle get displayMedium => AppTypography.displayMedium;
  static TextStyle get displaySmall => AppTypography.displaySmall;
  static TextStyle get headlineLarge => AppTypography.headlineLarge;
  static TextStyle get headlineMedium => AppTypography.headlineMedium;
  static TextStyle get headlineSmall => AppTypography.headlineSmall;
  static TextStyle get titleLarge => AppTypography.titleLarge;
  static TextStyle get titleMedium => AppTypography.titleMedium;
  static TextStyle get titleSmall => AppTypography.titleSmall;
  static TextStyle get bodyLarge => AppTypography.bodyLarge;
  static TextStyle get bodyMedium => AppTypography.bodyMedium;
  static TextStyle get bodySmall => AppTypography.bodySmall;
  static TextStyle get labelLarge => AppTypography.labelLarge;
  static TextStyle get labelMedium => AppTypography.labelMedium;
  static TextStyle get labelSmall => AppTypography.labelSmall;
  static TextStyle get code => AppTypography.code;
  
  /// Returns typography for dark theme
  static TextStyle get darkBodyMedium => AppDarkTypography.bodyMedium;
  static TextStyle get darkChatMessageUser => AppDarkTypography.chatMessageUser;
  static TextStyle get darkChatMessageAssistant => AppDarkTypography.chatMessageAssistant;
}
