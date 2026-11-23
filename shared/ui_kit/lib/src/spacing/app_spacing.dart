/// App spacing definitions based on the Alpaca Design System.
/// 
/// This file defines the complete spacing scale (4px base grid) for the application.
/// 
/// Usage:
/// ```dart
/// SizedBox(height: AppSpacing.md),
/// Padding(padding: EdgeInsets.all(AppSpacing.mdLg)),
/// ```
library;

import 'package:material_ui/material_ui.dart';

/// Spacing scale based on 4px base grid
class AppSpacing {
  /// Padding around an `AlertDialog`'s content: 16 below the title and above
  /// the actions, 24 at the sides.
  static const EdgeInsets dialogContent = EdgeInsets.fromLTRB(24, 16, 24, 16);

  // No spacing
  static const double none = 0;
  
  // Extra small
  static const double xs = 4;
  
  // Small
  static const double sm = 8;
  
  // Medium
  static const double md = 12;
  
  // Medium-large
  static const double mdLg = 16;
  
  // Large
  static const double lg = 20;
  
  // Extra large
  static const double xl = 24;
  
  // Extra large 2
  static const double xl2 = 28;
  
  // Extra-extra large
  static const double xxl = 32;
  
  // Extra-extra large 2
  static const double xxl2 = 36;
  
  // Extra-extra large 3
  static const double xxl3 = 40;
  
  // Extra-extra large 4 (minimum touch target)
  static const double xxl4 = 44;
  
  // Extra-extra large 5
  static const double xxl5 = 48;
  
  // Convenience getters for EdgeInsets
  static const EdgeInsets noneInsets = EdgeInsets.zero;
  static const EdgeInsets xsInsets = EdgeInsets.all(xs);
  static const EdgeInsets smInsets = EdgeInsets.all(sm);
  static const EdgeInsets mdInsets = EdgeInsets.all(md);
  static const EdgeInsets mdLgInsets = EdgeInsets.all(mdLg);
  static const EdgeInsets lgInsets = EdgeInsets.all(lg);
  static const EdgeInsets xlInsets = EdgeInsets.all(xl);
  static const EdgeInsets xxlInsets = EdgeInsets.all(xxl);
  
  // Horizontal and vertical insets
  static const EdgeInsets xsHorizontal = EdgeInsets.symmetric(horizontal: xs);
  static const EdgeInsets smHorizontal = EdgeInsets.symmetric(horizontal: sm);
  static const EdgeInsets mdHorizontal = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets mdLgHorizontal = EdgeInsets.symmetric(horizontal: mdLg);
  static const EdgeInsets lgHorizontal = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets xlHorizontal = EdgeInsets.symmetric(horizontal: xl);
  static const EdgeInsets xxlHorizontal = EdgeInsets.symmetric(horizontal: xxl);
  
  static const EdgeInsets xsVertical = EdgeInsets.symmetric(vertical: xs);
  static const EdgeInsets smVertical = EdgeInsets.symmetric(vertical: sm);
  static const EdgeInsets mdVertical = EdgeInsets.symmetric(vertical: md);
  static const EdgeInsets mdLgVertical = EdgeInsets.symmetric(vertical: mdLg);
  static const EdgeInsets lgVertical = EdgeInsets.symmetric(vertical: lg);
  static const EdgeInsets xlVertical = EdgeInsets.symmetric(vertical: xl);
  static const EdgeInsets xxlVertical = EdgeInsets.symmetric(vertical: xxl);
  
  // Only insets
  static const EdgeInsets onlyTopSm = EdgeInsets.only(top: sm);
  static const EdgeInsets onlyBottomSm = EdgeInsets.only(bottom: sm);
  static const EdgeInsets onlyLeftSm = EdgeInsets.only(left: sm);
  static const EdgeInsets onlyRightSm = EdgeInsets.only(right: sm);
  
  static const EdgeInsets onlyTopMd = EdgeInsets.only(top: md);
  static const EdgeInsets onlyBottomMd = EdgeInsets.only(bottom: md);
  static const EdgeInsets onlyLeftMd = EdgeInsets.only(left: md);
  static const EdgeInsets onlyRightMd = EdgeInsets.only(right: md);
  
  static const EdgeInsets onlyTopMdLg = EdgeInsets.only(top: mdLg);
  static const EdgeInsets onlyBottomMdLg = EdgeInsets.only(bottom: mdLg);
  static const EdgeInsets onlyLeftMdLg = EdgeInsets.only(left: mdLg);
  static const EdgeInsets onlyRightMdLg = EdgeInsets.only(right: mdLg);
  
  // Padding presets for common components
  static const EdgeInsets buttonPadding = EdgeInsets.symmetric(
    horizontal: mdLg,
    vertical: sm,
  );
  
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);
  static const EdgeInsets cardPaddingSmall = EdgeInsets.all(mdLg);
  static const EdgeInsets cardPaddingLarge = EdgeInsets.all(xl);
  
  static const EdgeInsets inputPadding = EdgeInsets.symmetric(
    horizontal: mdLg,
    vertical: md,
  );
  
  static const EdgeInsets listItemPadding = EdgeInsets.symmetric(
    horizontal: mdLg,
    vertical: md,
  );
  
  static const EdgeInsets pagePadding = EdgeInsets.all(xxl);
  static const EdgeInsets pagePaddingSmall = EdgeInsets.all(lg);
  
  // Touch target minimum
  static const double minTouchTarget = xxl4;
  
  // Helper to create SizedBox with spacing
  static Widget get heightXs => const SizedBox(height: xs);
  static Widget get heightSm => const SizedBox(height: sm);
  static Widget get heightMd => const SizedBox(height: md);
  static Widget get heightMdLg => const SizedBox(height: mdLg);
  static Widget get heightLg => const SizedBox(height: lg);
  static Widget get heightXl => const SizedBox(height: xl);
  static Widget get heightXxl => const SizedBox(height: xxl);
  
  static Widget get widthXs => const SizedBox(width: xs);
  static Widget get widthSm => const SizedBox(width: sm);
  static Widget get widthMd => const SizedBox(width: md);
  static Widget get widthMdLg => const SizedBox(width: mdLg);
  static Widget get widthLg => const SizedBox(width: lg);
  static Widget get widthXl => const SizedBox(width: xl);
  static Widget get widthXxl => const SizedBox(width: xxl);
}

/// Gap widgets for Row and Column
class AppGaps {
  static const Widget gapXs = SizedBox(width: AppSpacing.xs, height: AppSpacing.xs);
  static const Widget gapSm = SizedBox(width: AppSpacing.sm, height: AppSpacing.sm);
  static const Widget gapMd = SizedBox(width: AppSpacing.md, height: AppSpacing.md);
  static const Widget gapMdLg = SizedBox(width: AppSpacing.mdLg, height: AppSpacing.mdLg);
  static const Widget gapLg = SizedBox(width: AppSpacing.lg, height: AppSpacing.lg);
  static const Widget gapXl = SizedBox(width: AppSpacing.xl, height: AppSpacing.xl);
  static const Widget gapXxl = SizedBox(width: AppSpacing.xxl, height: AppSpacing.xxl);
  
  // For use in Row (horizontal gaps)
  static Widget get hGapXs => const SizedBox(width: AppSpacing.xs);
  static Widget get hGapSm => const SizedBox(width: AppSpacing.sm);
  static Widget get hGapMd => const SizedBox(width: AppSpacing.md);
  static Widget get hGapMdLg => const SizedBox(width: AppSpacing.mdLg);
  static Widget get hGapLg => const SizedBox(width: AppSpacing.lg);
  static Widget get hGapXl => const SizedBox(width: AppSpacing.xl);
  static Widget get hGapXxl => const SizedBox(width: AppSpacing.xxl);
  
  // For use in Column (vertical gaps)
  static Widget get vGapXs => const SizedBox(height: AppSpacing.xs);
  static Widget get vGapSm => const SizedBox(height: AppSpacing.sm);
  static Widget get vGapMd => const SizedBox(height: AppSpacing.md);
  static Widget get vGapMdLg => const SizedBox(height: AppSpacing.mdLg);
  static Widget get vGapLg => const SizedBox(height: AppSpacing.lg);
  static Widget get vGapXl => const SizedBox(height: AppSpacing.xl);
  static Widget get vGapXxl => const SizedBox(height: AppSpacing.xxl);
}
