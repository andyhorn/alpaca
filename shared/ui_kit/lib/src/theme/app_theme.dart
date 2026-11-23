/// App theme definitions based on the Alpaca Design System.
///
/// This file provides the complete Material 3 theme configuration for the application.
///
/// Usage:
/// ```dart
/// MaterialApp(
///   theme: AppTheme.lightTheme,
///   darkTheme: AppTheme.darkTheme,
///   themeMode: ThemeMode.system,
/// );
/// ```
library;

import 'package:material_ui/material_ui.dart';

import '../colors/app_colors.dart';
import '../spacing/app_spacing.dart';
import '../typography/app_typography.dart';

/// Main app theme configuration
class AppTheme {
  /// Light theme
  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      primary: AppColors.primary,
      primaryContainer: AppColors.primaryContainer,
      onPrimary: AppColors.onPrimary,
      onPrimaryContainer: AppColors.onPrimaryContainer,
      secondary: AppColors.secondary,
      secondaryContainer: AppColors.secondaryContainer,
      onSecondary: AppColors.onSecondary,
      onSecondaryContainer: AppColors.onSecondaryContainer,
      tertiary: AppColors.tertiary,
      tertiaryContainer: AppColors.tertiaryContainer,
      onTertiary: AppColors.onTertiary,
      onTertiaryContainer: AppColors.onTertiaryContainer,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.border,
      surfaceContainerHighest: AppColors.surfaceContainerHighest,
      surfaceContainerHigh: AppColors.surfaceContainerHigh,
      surfaceContainer: AppColors.surfaceContainer,
      surfaceContainerLow: AppColors.surfaceContainerLow,
      surfaceContainerLowest: AppColors.surfaceContainerLowest,
      error: AppColors.error,
      errorContainer: AppColors.errorContainer,
      onError: AppColors.onError,
      onErrorContainer: AppColors.onErrorContainer,
      inverseSurface: AppColors.inverseSurface,
      onInverseSurface: AppColors.onInverseSurface,
      inversePrimary: AppColors.inversePrimary,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: AppFonts.primary,
      fontFamilyFallback: AppFonts.fontFamily,
      textTheme: _buildLightTextTheme(colorScheme),
      primaryTextTheme: _buildLightTextTheme(colorScheme),
      iconTheme: IconThemeData(
        color: AppColors.getTextSecondaryColor(Brightness.light),
      ),
      appBarTheme: _buildAppBarTheme(colorScheme),
      cardTheme: _buildCardTheme(colorScheme),
      dialogTheme: _buildDialogTheme(colorScheme),
      bottomAppBarTheme: _buildBottomAppBarTheme(colorScheme),
      floatingActionButtonTheme: _buildFloatingActionButtonTheme(colorScheme),
      elevatedButtonTheme: _buildElevatedButtonTheme(colorScheme),
      filledButtonTheme: _buildFilledButtonTheme(colorScheme),
      outlinedButtonTheme: _buildOutlinedButtonTheme(colorScheme),
      textButtonTheme: _buildTextButtonTheme(colorScheme),
      iconButtonTheme: _buildIconButtonTheme(colorScheme),
      inputDecorationTheme: _buildInputDecorationTheme(colorScheme),
      listTileTheme: _buildListTileTheme(colorScheme),
      chipTheme: _buildChipTheme(colorScheme),
      badgeTheme: _buildBadgeTheme(colorScheme),
      dividerTheme: _buildDividerTheme(colorScheme),
      snackBarTheme: _buildSnackBarTheme(colorScheme),
      tooltipTheme: _buildTooltipTheme(colorScheme),
      progressIndicatorTheme: _buildProgressIndicatorTheme(colorScheme),
    );
  }

  /// Dark theme
  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
      primary: AppDarkColors.primary,
      primaryContainer: AppDarkColors.primaryContainer,
      onPrimary: AppDarkColors.onPrimary,
      onPrimaryContainer: AppDarkColors.onPrimaryContainer,
      secondary: AppDarkColors.secondary,
      secondaryContainer: AppDarkColors.secondaryContainer,
      onSecondary: AppDarkColors.onSecondary,
      onSecondaryContainer: AppDarkColors.onSecondaryContainer,
      tertiary: AppDarkColors.tertiary,
      tertiaryContainer: AppDarkColors.tertiaryContainer,
      onTertiary: AppDarkColors.onTertiary,
      onTertiaryContainer: AppDarkColors.onTertiaryContainer,
      surface: AppDarkColors.surface,
      onSurface: AppDarkColors.textPrimary,
      onSurfaceVariant: AppDarkColors.textSecondary,
      outline: AppDarkColors.border,
      outlineVariant: AppDarkColors.border,
      surfaceContainerHighest: AppDarkColors.surfaceContainerHighest,
      surfaceContainerHigh: AppDarkColors.surfaceContainerHigh,
      surfaceContainer: AppDarkColors.surfaceContainer,
      surfaceContainerLow: AppDarkColors.surfaceContainerLow,
      surfaceContainerLowest: AppDarkColors.surfaceContainerLowest,
      error: AppDarkColors.error,
      errorContainer: AppDarkColors.errorContainer,
      onError: AppDarkColors.onError,
      onErrorContainer: AppDarkColors.onErrorContainer,
      inverseSurface: AppDarkColors.inverseSurface,
      onInverseSurface: AppDarkColors.onInverseSurface,
      inversePrimary: AppDarkColors.inversePrimary,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppDarkColors.background,
      fontFamily: AppFonts.primary,
      fontFamilyFallback: AppFonts.fontFamily,
      textTheme: _buildDarkTextTheme(colorScheme),
      primaryTextTheme: _buildDarkTextTheme(colorScheme),
      iconTheme: IconThemeData(
        color: AppColors.getTextSecondaryColor(Brightness.dark),
      ),
      appBarTheme: _buildAppBarTheme(colorScheme, isDark: true),
      cardTheme: _buildCardTheme(colorScheme, isDark: true),
      dialogTheme: _buildDialogTheme(colorScheme, isDark: true),
      bottomAppBarTheme: _buildBottomAppBarTheme(colorScheme, isDark: true),
      floatingActionButtonTheme: _buildFloatingActionButtonTheme(
        colorScheme,
        isDark: true,
      ),
      elevatedButtonTheme: _buildElevatedButtonTheme(colorScheme, isDark: true),
      filledButtonTheme: _buildFilledButtonTheme(colorScheme, isDark: true),
      outlinedButtonTheme: _buildOutlinedButtonTheme(colorScheme, isDark: true),
      textButtonTheme: _buildTextButtonTheme(colorScheme, isDark: true),
      iconButtonTheme: _buildIconButtonTheme(colorScheme, isDark: true),
      inputDecorationTheme: _buildInputDecorationTheme(
        colorScheme,
        isDark: true,
      ),
      listTileTheme: _buildListTileTheme(colorScheme, isDark: true),
      chipTheme: _buildChipTheme(colorScheme, isDark: true),
      badgeTheme: _buildBadgeTheme(colorScheme, isDark: true),
      dividerTheme: _buildDividerTheme(colorScheme, isDark: true),
      snackBarTheme: _buildSnackBarTheme(colorScheme, isDark: true),
      tooltipTheme: _buildTooltipTheme(colorScheme, isDark: true),
      progressIndicatorTheme: _buildProgressIndicatorTheme(
        colorScheme,
        isDark: true,
      ),
    );
  }

  /// Build text theme for light mode
  static TextTheme _buildLightTextTheme(ColorScheme colorScheme) {
    return TextTheme(
      displayLarge: AppTypography.displayLarge.copyWith(
        color: colorScheme.onSurface,
      ),
      displayMedium: AppTypography.displayMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      displaySmall: AppTypography.displaySmall.copyWith(
        color: colorScheme.onSurface,
      ),
      headlineLarge: AppTypography.headlineLarge.copyWith(
        color: colorScheme.onSurface,
      ),
      headlineMedium: AppTypography.headlineMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      headlineSmall: AppTypography.headlineSmall.copyWith(
        color: colorScheme.onSurface,
      ),
      titleLarge: AppTypography.titleLarge.copyWith(
        color: colorScheme.onSurface,
      ),
      titleMedium: AppTypography.titleMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      titleSmall: AppTypography.titleSmall.copyWith(
        color: colorScheme.onSurface,
      ),
      bodyLarge: AppTypography.bodyLarge.copyWith(color: colorScheme.onSurface),
      bodyMedium: AppTypography.bodyMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      bodySmall: AppTypography.bodySmall.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      labelLarge: AppTypography.labelLarge.copyWith(
        color: colorScheme.onSurface,
      ),
      labelMedium: AppTypography.labelMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      labelSmall: AppTypography.labelSmall.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }

  /// Build text theme for dark mode
  static TextTheme _buildDarkTextTheme(ColorScheme colorScheme) {
    return TextTheme(
      displayLarge: AppTypography.displayLarge.copyWith(
        color: colorScheme.onSurface,
      ),
      displayMedium: AppTypography.displayMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      displaySmall: AppTypography.displaySmall.copyWith(
        color: colorScheme.onSurface,
      ),
      headlineLarge: AppTypography.headlineLarge.copyWith(
        color: colorScheme.onSurface,
      ),
      headlineMedium: AppTypography.headlineMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      headlineSmall: AppTypography.headlineSmall.copyWith(
        color: colorScheme.onSurface,
      ),
      titleLarge: AppTypography.titleLarge.copyWith(
        color: colorScheme.onSurface,
      ),
      titleMedium: AppTypography.titleMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      titleSmall: AppTypography.titleSmall.copyWith(
        color: colorScheme.onSurface,
      ),
      bodyLarge: AppTypography.bodyLarge.copyWith(color: colorScheme.onSurface),
      bodyMedium: AppTypography.bodyMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      bodySmall: AppTypography.bodySmall.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      labelLarge: AppTypography.labelLarge.copyWith(
        color: colorScheme.onSurface,
      ),
      labelMedium: AppTypography.labelMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      labelSmall: AppTypography.labelSmall.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }

  /// Build app bar theme
  static AppBarTheme _buildAppBarTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return AppBarTheme(
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      iconTheme: IconThemeData(
        color: AppColors.getTextPrimaryColor(colorScheme.brightness),
      ),
      actionsIconTheme: IconThemeData(
        color: AppColors.getTextSecondaryColor(colorScheme.brightness),
      ),
      elevation: 0,
      centerTitle: false,
      titleTextStyle: AppTypography.titleLarge.copyWith(
        color: colorScheme.onSurface,
      ),
      toolbarHeight: 64,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
    );
  }

  /// Build card theme
  static CardThemeData _buildCardTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return CardThemeData(
      color: colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
      shadowColor: isDark ? Colors.black : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: EdgeInsets.zero,
    );
  }

  /// Build dialog theme
  static DialogThemeData _buildDialogTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return DialogThemeData(
      backgroundColor: colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      constraints: const BoxConstraints(minWidth: 358, maxWidth: 358),
      barrierColor:
          (isDark ? colorScheme.surfaceContainerLowest : AppColors.textPrimary)
              .withValues(alpha: 0.45),
      elevation: 3,
      shadowColor: isDark ? Colors.black : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: AppTypography.titleLarge.copyWith(
        color: colorScheme.onSurface,
      ),
      contentTextStyle: AppTypography.bodyMedium.copyWith(
        color: colorScheme.onSurface,
      ),
    );
  }

  /// Build bottom app bar theme
  static BottomAppBarThemeData _buildBottomAppBarTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return BottomAppBarThemeData(
      color: colorScheme.surfaceContainer,
      elevation: 2,
      height: 64,
      padding: EdgeInsets.zero,
      shape: const CircularNotchedRectangle(),
    );
  }

  /// Build floating action button theme
  static FloatingActionButtonThemeData _buildFloatingActionButtonTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return FloatingActionButtonThemeData(
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      elevation: 3,
      focusElevation: 4,
      hoverElevation: 4,
      highlightElevation: 4,
      shape: const StadiumBorder(),
      extendedPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      extendedTextStyle: AppTypography.labelLarge,
      extendedIconLabelSpacing: AppSpacing.sm,
    );
  }

  /// Build elevated button theme
  static ElevatedButtonThemeData _buildElevatedButtonTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: AppTypography.labelLarge,
        minimumSize: const Size(48, 48),
      ),
    );
  }

  /// Build filled button theme
  static FilledButtonThemeData _buildFilledButtonTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: AppTypography.labelLarge,
        minimumSize: const Size(48, 48),
      ),
    );
  }

  /// Build outlined button theme
  static OutlinedButtonThemeData _buildOutlinedButtonTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colorScheme.primary,
        backgroundColor: Colors.transparent,
        side: BorderSide(color: colorScheme.outline, width: 1),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: AppTypography.labelLarge,
        minimumSize: const Size(48, 48),
      ),
    );
  }

  /// Build text button theme
  static TextButtonThemeData _buildTextButtonTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colorScheme.primary,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        textStyle: AppTypography.labelLarge,
        minimumSize: const Size(48, 48),
      ),
    );
  }

  /// Build icon button theme
  static IconButtonThemeData _buildIconButtonTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.getTextSecondaryColor(
          colorScheme.brightness,
        ),
        padding: const EdgeInsets.all(8),
        minimumSize: const Size(40, 40),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }

  /// Build input decoration theme
  static InputDecorationTheme _buildInputDecorationTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.surfaceContainerHighest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.outline, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.outline, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.error, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.error, width: 2),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.outlineVariant, width: 1),
      ),
      hintStyle: AppTypography.bodyMedium.copyWith(
        color: isDark ? AppDarkColors.textTertiary : AppColors.textSecondary,
      ),
      labelStyle: AppTypography.labelLarge.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      errorStyle: AppTypography.labelSmall.copyWith(color: colorScheme.error),
      helperStyle: AppTypography.bodySmall.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }

  /// Build list tile theme
  static ListTileThemeData _buildListTileTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      titleTextStyle: AppTypography.titleMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      subtitleTextStyle: AppTypography.bodySmall.copyWith(
        color: AppColors.getTextTertiaryColor(colorScheme.brightness),
      ),
      leadingAndTrailingTextStyle: AppTypography.labelSmall.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      iconColor: AppColors.getTextSecondaryColor(colorScheme.brightness),
      tileColor: colorScheme.surface,
      selectedTileColor: colorScheme.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
  }

  /// Build chip theme
  static ChipThemeData _buildChipTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return ChipThemeData(
      backgroundColor: colorScheme.surfaceContainerHigh,
      surfaceTintColor: colorScheme.primary,
      labelStyle: AppTypography.labelMedium.copyWith(
        color: colorScheme.onSurface,
      ),
      secondaryLabelStyle: AppTypography.labelMedium.copyWith(
        color: colorScheme.onPrimaryContainer,
      ),
      brightness: isDark ? Brightness.dark : Brightness.light,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide.none,
      checkmarkColor: colorScheme.onSurface,
      deleteIconColor: colorScheme.onSurfaceVariant,
      disabledColor: colorScheme.surfaceContainerHighest,
    );
  }

  /// Build badge theme
  static BadgeThemeData _buildBadgeTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return BadgeThemeData(
      backgroundColor: colorScheme.primary,
      textColor: colorScheme.onPrimary,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      textStyle: AppTypography.labelSmall,
    );
  }

  /// Build divider theme
  static DividerThemeData _buildDividerTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return DividerThemeData(
      color: colorScheme.outlineVariant,
      thickness: 1,
      space: 1,
      indent: 0,
      endIndent: 0,
    );
  }

  /// Build snack bar theme
  static SnackBarThemeData _buildSnackBarTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return SnackBarThemeData(
      backgroundColor: colorScheme.inverseSurface,
      contentTextStyle: AppTypography.bodyMedium.copyWith(
        color: colorScheme.onInverseSurface,
      ),
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      behavior: SnackBarBehavior.floating,
      dismissDirection: DismissDirection.up,
    );
  }

  /// Build tooltip theme
  static TooltipThemeData _buildTooltipTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return TooltipThemeData(
      decoration: BoxDecoration(
        color: isDark ? colorScheme.surface : colorScheme.inverseSurface,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: AppTypography.labelSmall.copyWith(
        color: isDark ? colorScheme.onSurface : colorScheme.onInverseSurface,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      margin: const EdgeInsets.all(0),
      constraints: const BoxConstraints(minHeight: 24),
      waitDuration: const Duration(milliseconds: 500),
      showDuration: const Duration(seconds: 2),
    );
  }

  /// Build progress indicator theme
  static ProgressIndicatorThemeData _buildProgressIndicatorTheme(
    ColorScheme colorScheme, {
    bool isDark = false,
  }) {
    return ProgressIndicatorThemeData(
      color: colorScheme.primary,
      linearTrackColor: colorScheme.primaryContainer,
      circularTrackColor: colorScheme.primaryContainer,
      refreshBackgroundColor: colorScheme.primaryContainer,
    );
  }
}
