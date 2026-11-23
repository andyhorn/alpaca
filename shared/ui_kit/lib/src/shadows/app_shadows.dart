/// App shadow definitions based on the Alpaca Design System.
/// 
/// This file defines the elevation and shadow presets for the application.
/// 
/// Usage:
/// ```dart
/// Container(
///   decoration: BoxDecoration(
///     boxShadow: AppShadows.elevation1,
///   ),
/// )
/// ```
library;

import 'package:material_ui/material_ui.dart';

/// Shadow opacity values
class AppShadowOpacity {
  static const double lightAmbient = 0.06;
  static const double lightDirect = 0.10;
  static const double darkAmbient = 0.20;
  static const double darkDirect = 0.24;
}

/// Shadow colors
class AppShadowColors {
  static const Color lightShadow = Color(0xFF000000);
  static const Color darkShadow = Color(0xFF000000);
}

/// Elevation levels with shadows
class AppShadows {
  // No elevation
  static const List<BoxShadow> elevationNone = [];
  
  // Level 1 - Subtle elevation (cards)
  static const List<BoxShadow> elevation1 = [
    BoxShadow(
      offset: Offset(0, 1),
      blurRadius: 2,
      color: Color.fromRGBO(0, 0, 0, 0.06),
    ),
    BoxShadow(
      offset: Offset(0, 1),
      blurRadius: 3,
      color: Color.fromRGBO(0, 0, 0, 0.10),
    ),
  ];
  
  // Level 2 - Low elevation (raised cards)
  static const List<BoxShadow> elevation2 = [
    BoxShadow(
      offset: Offset(0, 1),
      blurRadius: 2,
      color: Color.fromRGBO(0, 0, 0, 0.06),
    ),
    BoxShadow(
      offset: Offset(0, 4),
      blurRadius: 8,
      color: Color.fromRGBO(0, 0, 0, 0.10),
    ),
  ];
  
  // Level 3 - Medium elevation (dialogs)
  static const List<BoxShadow> elevation3 = [
    BoxShadow(
      offset: Offset(0, 2),
      blurRadius: 4,
      color: Color.fromRGBO(0, 0, 0, 0.06),
    ),
    BoxShadow(
      offset: Offset(0, 8),
      blurRadius: 16,
      color: Color.fromRGBO(0, 0, 0, 0.10),
    ),
  ];
  
  // Level 4 - High elevation (modals)
  static const List<BoxShadow> elevation4 = [
    BoxShadow(
      offset: Offset(0, 4),
      blurRadius: 8,
      color: Color.fromRGBO(0, 0, 0, 0.06),
    ),
    BoxShadow(
      offset: Offset(0, 16),
      blurRadius: 24,
      color: Color.fromRGBO(0, 0, 0, 0.10),
    ),
  ];
  
  // Level 5 - Maximum elevation (tooltips)
  static const List<BoxShadow> elevation5 = [
    BoxShadow(
      offset: Offset(0, 8),
      blurRadius: 16,
      color: Color.fromRGBO(0, 0, 0, 0.06),
    ),
    BoxShadow(
      offset: Offset(0, 24),
      blurRadius: 32,
      color: Color.fromRGBO(0, 0, 0, 0.10),
    ),
  ];
  
  // Dark theme shadows
  static const List<BoxShadow> darkElevation1 = [
    BoxShadow(
      offset: Offset(0, 1),
      blurRadius: 2,
      color: Color.fromRGBO(0, 0, 0, 0.20),
    ),
    BoxShadow(
      offset: Offset(0, 1),
      blurRadius: 3,
      color: Color.fromRGBO(0, 0, 0, 0.24),
    ),
  ];
  
  static const List<BoxShadow> darkElevation2 = [
    BoxShadow(
      offset: Offset(0, 1),
      blurRadius: 2,
      color: Color.fromRGBO(0, 0, 0, 0.20),
    ),
    BoxShadow(
      offset: Offset(0, 4),
      blurRadius: 8,
      color: Color.fromRGBO(0, 0, 0, 0.24),
    ),
  ];
  
  static const List<BoxShadow> darkElevation3 = [
    BoxShadow(
      offset: Offset(0, 2),
      blurRadius: 4,
      color: Color.fromRGBO(0, 0, 0, 0.20),
    ),
    BoxShadow(
      offset: Offset(0, 8),
      blurRadius: 16,
      color: Color.fromRGBO(0, 0, 0, 0.24),
    ),
  ];
  
  // Helper to get elevation based on level
  static List<BoxShadow> getElevation(int level, {bool isDark = false}) {
    switch (level) {
      case 0:
        return elevationNone;
      case 1:
        return isDark ? darkElevation1 : elevation1;
      case 2:
        return isDark ? darkElevation2 : elevation2;
      case 3:
        return isDark ? darkElevation3 : elevation3;
      case 4:
        return elevation4;
      case 5:
        return elevation5;
      default:
        return elevationNone;
    }
  }
  
  // Single layer shadows for specific use cases
  static const BoxShadow smallShadow = BoxShadow(
    offset: Offset(0, 1),
    blurRadius: 2,
    color: Color.fromRGBO(0, 0, 0, 0.06),
  );
  
  static const BoxShadow mediumShadow = BoxShadow(
    offset: Offset(0, 2),
    blurRadius: 4,
    color: Color.fromRGBO(0, 0, 0, 0.10),
  );
  
  static const BoxShadow largeShadow = BoxShadow(
    offset: Offset(0, 4),
    blurRadius: 8,
    color: Color.fromRGBO(0, 0, 0, 0.10),
  );
}

/// Elevation presets for common components
class AppElevation {
  // Cards
  static const int cardElevation = 1;
  static const int raisedCardElevation = 2;
  static const int featuredCardElevation = 3;
  
  // Dialogs and modals
  static const int dialogElevation = 3;
  static const int modalElevation = 4;
  static const int bottomSheetElevation = 3;
  
  // Buttons
  static const int buttonElevation = 0;
  static const int raisedButtonElevation = 1;
  static const int pressedButtonElevation = 2;
  
  // Inputs
  static const int inputElevation = 0;
  static const int focusedInputElevation = 0;
  
  // Tooltips
  static const int tooltipElevation = 5;
  
  // Helper to get BoxShadow list for component
  static List<BoxShadow> get cardShadow => AppShadows.elevation1;
  static List<BoxShadow> get raisedCardShadow => AppShadows.elevation2;
  static List<BoxShadow> get dialogShadow => AppShadows.elevation3;
  static List<BoxShadow> get modalShadow => AppShadows.elevation4;
  static List<BoxShadow> get tooltipShadow => AppShadows.elevation5;
}

/// Shadow presets for different themes
class AppThemeShadows {
  static List<BoxShadow> get cardShadow => AppShadows.elevation1;
  static List<BoxShadow> get raisedCardShadow => AppShadows.elevation2;
  static List<BoxShadow> get dialogShadow => AppShadows.elevation3;
  
  // Dark theme shadows
  static List<BoxShadow> get darkCardShadow => AppShadows.darkElevation1;
  static List<BoxShadow> get darkRaisedCardShadow => AppShadows.darkElevation2;
  static List<BoxShadow> get darkDialogShadow => AppShadows.darkElevation3;
}
