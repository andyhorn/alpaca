/// App color definitions based on the Alpaca Design System.
/// These colors are derived from the primary seed color #6B4F36 (Warm Brown).
/// 
/// Usage:
/// ```dart
/// Text(
///   'Hello',
///   style: TextStyle(color: AppColors.primary),
/// )
/// ```
library;

import 'package:material_ui/material_ui.dart';

/// Primary color palette
class AppPrimaryColors {
  static const Color primary = Color(0xFF6B4F36);
  static const Color primaryContainer = Color(0xFFE8D5C4);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFF2B180C);
  static const Color primaryLight = Color(0xFF9E7F62);
  static const Color primaryDark = Color(0xFF4A3424);
}

/// Secondary color palette
class AppSecondaryColors {
  static const Color secondary = Color(0xFF7C4A38);
  static const Color secondaryContainer = Color(0xFFF5D9D0);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onSecondaryContainer = Color(0xFF331308);
  static const Color secondaryLight = Color(0xFFA67C6A);
  static const Color secondaryDark = Color(0xFF5C3D2C);
}

/// Tertiary color palette
class AppTertiaryColors {
  static const Color tertiary = Color(0xFF9E4738);
  static const Color tertiaryContainer = Color(0xFFFFD9D1);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color onTertiaryContainer = Color(0xFF410002);
  static const Color tertiaryLight = Color(0xFFC87562);
  static const Color tertiaryDark = Color(0xFF703728);
}

/// Surface color palette
class AppSurfaceColors {
  static const Color surface = Color(0xFFF8F5F2);
  static const Color surfaceVariant = Color(0xFFE8E0D8);
  static const Color surfaceContainerHighest = Color(0xFFE8D5C4);
  static const Color surfaceContainerHigh = Color(0xFFE8D5C4);
  static const Color surfaceContainer = Color(0xFFF5D9D0);
  static const Color surfaceContainerLow = Color(0xFFF8F5F2);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
}

/// Neutral color palette (text, borders, backgrounds)
class AppNeutralColors {
  static const Color textPrimary = Color(0xFF1F1F1F);
  static const Color textSecondary = Color(0xFF4A4A4A);
  static const Color textTertiary = Color(0xFF6B6B6B);
  static const Color textMuted = Color(0xFFA0A0A0);
  static const Color border = Color(0xFFE8E0D8);
  static const Color borderStrong = Color(0xFF4A4A4A);
  static const Color borderSubtle = Color(0xFFE8E0D8);
}

/// Status color palette
class AppStatusColors {
  // Success
  static const Color success = Color(0xFF2E7D32);
  static const Color successContainer = Color(0xFFC8E6C9);
  static const Color onSuccess = Color(0xFFFFFFFF);
  static const Color onSuccessContainer = Color(0xFF005005);
  
  // Warning
  static const Color warning = Color(0xFFFF8F00);
  static const Color warningContainer = Color(0xFFFFE0B2);
  static const Color onWarning = Color(0xFF000000);
  static const Color onWarningContainer = Color(0xFFFF6F00);
  
  // Error
  static const Color error = Color(0xFFC62828);
  static const Color errorContainer = Color(0xFFFFCDD2);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color onErrorContainer = Color(0xFF650000);
  
  // Info
  static const Color info = Color(0xFF0288D1);
  static const Color infoContainer = Color(0xFFB3E5FC);
  static const Color onInfo = Color(0xFFFFFFFF);
  static const Color onInfoContainer = Color(0xFF004C67);
}

/// Background colors
class AppBackgroundColors {
  static const Color background = Color(0xFFFAFAFA);
  static const Color onBackground = Color(0xFF1F1F1F);
}

/// Inverse colors (snack bars)
class AppInverseColors {
  static const Color inverseSurface = Color(0xFF372F28);
  static const Color onInverseSurface = Color(0xFFFEEEE3);
  static const Color inversePrimary = Color(0xFFFEB877);
}

/// Dark theme color palette
class AppDarkColors {
  static const Color primary = Color(0xFF9E7F62);
  static const Color primaryContainer = Color(0xFF4A3424);
  static const Color onPrimary = Color(0xFF1A120D);
  static const Color onPrimaryContainer = Color(0xFFE8D5C4);
  
  static const Color secondary = Color(0xFFA67C6A);
  static const Color secondaryContainer = Color(0xFF5C3D2C);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onSecondaryContainer = Color(0xFFF5D9D0);
  
  static const Color tertiary = Color(0xFFC87562);
  static const Color tertiaryContainer = Color(0xFF703728);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color onTertiaryContainer = Color(0xFFFFD9D1);
  
  static const Color surface = Color(0xFF1A120D);
  static const Color surfaceVariant = Color(0xFF4C443D);
  static const Color surfaceContainerHighest = Color(0xFF362A20);
  static const Color surfaceContainerHigh = Color(0xFF4A3424);
  static const Color surfaceContainer = Color(0xFF5C3D2C);
  static const Color surfaceContainerLow = Color(0xFF1A120D);
  static const Color surfaceContainerLowest = Color(0xFF0B0603);
  
  static const Color textPrimary = Color(0xFFE8D5C4);
  static const Color textSecondary = Color(0xFFC8B8A8);
  static const Color textTertiary = Color(0xFFB8A898);
  static const Color textMuted = Color(0xFF847464);
  
  static const Color border = Color(0xFF4C443D);
  static const Color borderStrong = Color(0xFF7C6C5C);
  static const Color borderSubtle = Color(0xFF4C443D);
  
  static const Color background = Color(0xFF0B1117);
  static const Color onBackground = Color(0xFFE8D5C4);

  static const Color inverseSurface = Color(0xFFEFE0D5);
  static const Color onInverseSurface = Color(0xFF372F28);
  static const Color inversePrimary = Color(0xFF87521B);

  static const Color success = Color(0xFF4CAF50);
  static const Color successContainer = Color(0xFF1B5E20);
  static const Color onSuccess = Color(0xFFFFFFFF);
  static const Color onSuccessContainer = Color(0xFFC8E6C9);

  static const Color warning = Color(0xFFFF9800);
  static const Color warningContainer = Color(0xFFE65100);
  static const Color onWarning = Color(0xFF000000);
  static const Color onWarningContainer = Color(0xFFFFE0B2);

  static const Color error = Color(0xFFEF5350);
  static const Color errorContainer = Color(0xFFB71C1C);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color onErrorContainer = Color(0xFFFFCDD2);

  static const Color info = Color(0xFF29B6F6);
  static const Color infoContainer = Color(0xFF0277BD);
  static const Color onInfo = Color(0xFFFFFFFF);
  static const Color onInfoContainer = Color(0xFFB3E5FC);
}

/// Main app colors class for easy access
class AppColors {
  // Primary
  static const Color primary = AppPrimaryColors.primary;
  static const Color primaryContainer = AppPrimaryColors.primaryContainer;
  static const Color onPrimary = AppPrimaryColors.onPrimary;
  static const Color onPrimaryContainer = AppPrimaryColors.onPrimaryContainer;
  
  // Secondary
  static const Color secondary = AppSecondaryColors.secondary;
  static const Color secondaryContainer = AppSecondaryColors.secondaryContainer;
  static const Color onSecondary = AppSecondaryColors.onSecondary;
  static const Color onSecondaryContainer = AppSecondaryColors.onSecondaryContainer;
  
  // Tertiary
  static const Color tertiary = AppTertiaryColors.tertiary;
  static const Color tertiaryContainer = AppTertiaryColors.tertiaryContainer;
  static const Color onTertiary = AppTertiaryColors.onTertiary;
  static const Color onTertiaryContainer = AppTertiaryColors.onTertiaryContainer;
  
  // Surface
  static const Color surface = AppSurfaceColors.surface;
  static const Color surfaceVariant = AppSurfaceColors.surfaceVariant;
  static const Color surfaceContainerHighest = AppSurfaceColors.surfaceContainerHighest;
  static const Color surfaceContainerHigh = AppSurfaceColors.surfaceContainerHigh;
  static const Color surfaceContainer = AppSurfaceColors.surfaceContainer;
  static const Color surfaceContainerLow = AppSurfaceColors.surfaceContainerLow;
  static const Color surfaceContainerLowest = AppSurfaceColors.surfaceContainerLowest;
  
  // Text
  static const Color textPrimary = AppNeutralColors.textPrimary;
  static const Color textSecondary = AppNeutralColors.textSecondary;
  static const Color textTertiary = AppNeutralColors.textTertiary;
  static const Color textMuted = AppNeutralColors.textMuted;
  
  // Borders
  static const Color border = AppNeutralColors.border;
  static const Color borderStrong = AppNeutralColors.borderStrong;
  static const Color borderSubtle = AppNeutralColors.borderSubtle;
  
  // Status
  static const Color success = AppStatusColors.success;
  static const Color successContainer = AppStatusColors.successContainer;
  static const Color onSuccess = AppStatusColors.onSuccess;
  static const Color onSuccessContainer = AppStatusColors.onSuccessContainer;
  
  static const Color warning = AppStatusColors.warning;
  static const Color warningContainer = AppStatusColors.warningContainer;
  static const Color onWarning = AppStatusColors.onWarning;
  static const Color onWarningContainer = AppStatusColors.onWarningContainer;
  
  static const Color error = AppStatusColors.error;
  static const Color errorContainer = AppStatusColors.errorContainer;
  static const Color onError = AppStatusColors.onError;
  static const Color onErrorContainer = AppStatusColors.onErrorContainer;
  
  static const Color info = AppStatusColors.info;
  static const Color infoContainer = AppStatusColors.infoContainer;
  static const Color onInfo = AppStatusColors.onInfo;
  static const Color onInfoContainer = AppStatusColors.onInfoContainer;
  
  // Background
  static const Color background = AppBackgroundColors.background;
  static const Color onBackground = AppBackgroundColors.onBackground;

  // Inverse
  static const Color inverseSurface = AppInverseColors.inverseSurface;
  static const Color onInverseSurface = AppInverseColors.onInverseSurface;
  static const Color inversePrimary = AppInverseColors.inversePrimary;
  
  /// Returns the appropriate color based on brightness
  static Color getSurfaceColor(Brightness brightness) {
    return brightness == Brightness.light 
        ? AppSurfaceColors.surface 
        : AppDarkColors.surface;
  }
  
  /// Returns the appropriate text primary color based on brightness
  static Color getTextPrimaryColor(Brightness brightness) {
    return brightness == Brightness.light 
        ? AppNeutralColors.textPrimary 
        : AppDarkColors.textPrimary;
  }
  
  /// Returns the appropriate text secondary color based on brightness
  static Color getTextSecondaryColor(Brightness brightness) {
    return brightness == Brightness.light
        ? AppNeutralColors.textSecondary
        : AppDarkColors.textSecondary;
  }

  /// Returns the appropriate text tertiary color based on brightness
  static Color getTextTertiaryColor(Brightness brightness) {
    return brightness == Brightness.light
        ? AppNeutralColors.textTertiary
        : AppDarkColors.textTertiary;
  }

  /// Returns the appropriate surface variant color based on brightness
  static Color getSurfaceVariantColor(Brightness brightness) {
    return brightness == Brightness.light
        ? AppSurfaceColors.surfaceVariant
        : AppDarkColors.surfaceVariant;
  }

  /// Returns the appropriate muted text color based on brightness
  static Color getTextMutedColor(Brightness brightness) {
    return brightness == Brightness.light
        ? AppNeutralColors.textMuted
        : AppDarkColors.textMuted;
  }

  /// Returns the appropriate background color based on brightness
  static Color getBackgroundColor(Brightness brightness) {
    return brightness == Brightness.light 
        ? AppBackgroundColors.background 
        : AppDarkColors.background;
  }
}
