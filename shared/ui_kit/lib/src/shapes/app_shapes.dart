/// App shape definitions based on the Alpaca Design System.
/// 
/// This file defines border radius values and shape presets for the application.
/// 
/// Usage:
/// ```dart
/// Container(
///   decoration: BoxDecoration(
///     borderRadius: BorderRadius.circular(AppShapes.radiusMd),
///   ),
/// )
/// ```
library;

import 'package:material_ui/material_ui.dart';

/// Border radius scale
class AppShapes {
  // No radius
  static const double radiusNone = 0;
  
  // Extra small radius
  static const double radiusXs = 4;
  
  // Small radius
  static const double radiusSm = 6;
  
  // Small radius 2
  static const double radiusSm2 = 8;
  
  // Medium radius
  static const double radiusMd = 12;
  
  // Medium-large radius
  static const double radiusMdLg = 16;
  
  // Large radius
  static const double radiusLg = 20;
  
  // Extra large radius
  static const double radiusXl = 24;
  
  // Extra-extra large radius
  static const double radiusXxl = 28;
  
  // Full radius (pill/circle)
  static const double radiusFull = 9999;
  
  // Predefined BorderRadius values
  static const BorderRadius radiusNoneBorder = BorderRadius.zero;
  static const BorderRadius radiusXsBorder = BorderRadius.all(Radius.circular(radiusXs));
  static const BorderRadius radiusSmBorder = BorderRadius.all(Radius.circular(radiusSm));
  static const BorderRadius radiusSm2Border = BorderRadius.all(Radius.circular(radiusSm2));
  static const BorderRadius radiusMdBorder = BorderRadius.all(Radius.circular(radiusMd));
  static const BorderRadius radiusMdLgBorder = BorderRadius.all(Radius.circular(radiusMdLg));
  static const BorderRadius radiusLgBorder = BorderRadius.all(Radius.circular(radiusLg));
  static const BorderRadius radiusXlBorder = BorderRadius.all(Radius.circular(radiusXl));
  static const BorderRadius radiusXxlBorder = BorderRadius.all(Radius.circular(radiusXxl));
  
  // Predefined BorderRadiusGeometry for different corner configurations
  static BorderRadius get topRounded => const BorderRadius.vertical(
    top: Radius.circular(radiusMd),
  );
  
  static BorderRadius get bottomRounded => const BorderRadius.vertical(
    bottom: Radius.circular(radiusMd),
  );
  
  static BorderRadius get leftRounded => const BorderRadius.horizontal(
    left: Radius.circular(radiusMd),
  );
  
  static BorderRadius get rightRounded => const BorderRadius.horizontal(
    right: Radius.circular(radiusMd),
  );
  
  // Chat bubble shapes
  static BorderRadius get userMessageBorder => BorderRadius.only(
    topLeft: Radius.circular(radiusMdLg),
    topRight: Radius.circular(radiusMdLg),
    bottomLeft: Radius.circular(radiusMdLg),
    bottomRight: Radius.circular(radiusSm),
  );
  
  static BorderRadius get assistantMessageBorder => BorderRadius.only(
    topLeft: Radius.circular(radiusMdLg),
    topRight: Radius.circular(radiusMdLg),
    bottomLeft: Radius.circular(radiusSm),
    bottomRight: Radius.circular(radiusMdLg),
  );
  
  static BorderRadius get systemMessageBorder => BorderRadius.all(
    Radius.circular(radiusSm2),
  );
  
  // Button shapes
  static BorderRadius get buttonBorder => radiusSm2Border;
  static BorderRadius get pillButtonBorder => BorderRadius.all(
    Radius.circular(radiusFull),
  );
  static BorderRadius get iconButtonBorder => BorderRadius.all(
    Radius.circular(radiusSm),
  );
  
  // Card shapes
  static BorderRadius get cardBorder => radiusMdBorder;
  static BorderRadius get elevatedCardBorder => radiusLgBorder;
  static BorderRadius get featuredCardBorder => radiusXlBorder;
  
  // Input shapes
  static BorderRadius get textFieldBorder => radiusSm2Border;
  static BorderRadius get searchBarBorder => BorderRadius.all(
    Radius.circular(radiusFull),
  );
  static BorderRadius get textAreaBorder => radiusSm2Border;
  
  // Dialog shapes
  static BorderRadius get dialogBorder => radiusLgBorder;
  static BorderRadius get bottomSheetBorder => BorderRadius.only(
    topLeft: Radius.circular(radiusXl),
    topRight: Radius.circular(radiusXl),
  );
  static BorderRadius get popoverBorder => radiusMdBorder;
  
  // Chip shapes
  static BorderRadius get chipBorder => BorderRadius.all(
    Radius.circular(radiusFull),
  );
  static BorderRadius get badgeBorder => BorderRadius.all(
    Radius.circular(radiusSm),
  );
  
  // Helper to create BorderRadius with specific radius
  static BorderRadius circular(double radius) => BorderRadius.circular(radius);
  
  // Helper to create BorderRadius with different values for each corner
  static BorderRadius only({
    double topLeft = 0,
    double topRight = 0,
    double bottomLeft = 0,
    double bottomRight = 0,
  }) => BorderRadius.only(
    topLeft: Radius.circular(topLeft),
    topRight: Radius.circular(topRight),
    bottomLeft: Radius.circular(bottomLeft),
    bottomRight: Radius.circular(bottomRight),
  );
}

/// Shape presets for common UI components
class AppShapePresets {
  // Buttons
  static ShapeDecoration get primaryButtonShape => ShapeDecoration(
    shape: RoundedRectangleBorder(
      borderRadius: AppShapes.buttonBorder,
    ),
  );
  
  static ShapeDecoration get pillButtonShape => ShapeDecoration(
    shape: RoundedRectangleBorder(
      borderRadius: AppShapes.pillButtonBorder,
    ),
  );
  
  // Cards
  static ShapeDecoration get cardShape => ShapeDecoration(
    shape: RoundedRectangleBorder(
      borderRadius: AppShapes.cardBorder,
    ),
  );
  
  static ShapeDecoration get elevatedCardShape => ShapeDecoration(
    shape: RoundedRectangleBorder(
      borderRadius: AppShapes.elevatedCardBorder,
    ),
  );
  
  // Inputs
  static ShapeDecoration get textFieldShape => ShapeDecoration(
    shape: RoundedRectangleBorder(
      borderRadius: AppShapes.textFieldBorder,
    ),
  );
  
  static ShapeDecoration get searchBarShape => ShapeDecoration(
    shape: RoundedRectangleBorder(
      borderRadius: AppShapes.searchBarBorder,
    ),
  );
  
  // Chat bubbles
  static ShapeDecoration get userMessageShape => ShapeDecoration(
    shape: RoundedRectangleBorder(
      borderRadius: AppShapes.userMessageBorder,
    ),
  );
  
  static ShapeDecoration get assistantMessageShape => ShapeDecoration(
    shape: RoundedRectangleBorder(
      borderRadius: AppShapes.assistantMessageBorder,
    ),
  );
  
  // Chips
  static ShapeDecoration get chipShape => ShapeDecoration(
    shape: RoundedRectangleBorder(
      borderRadius: AppShapes.chipBorder,
    ),
  );
  
  // Badges
  static ShapeDecoration get badgeShape => ShapeDecoration(
    shape: RoundedRectangleBorder(
      borderRadius: AppShapes.badgeBorder,
    ),
  );
}
