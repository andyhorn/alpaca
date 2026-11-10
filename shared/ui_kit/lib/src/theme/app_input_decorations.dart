import 'package:flutter/material.dart';

import '../shapes/app_shapes.dart';

/// Input decorations that the Material themes have no slot for.
class AppInputDecorations {
  const AppInputDecorations._();

  /// The design's transparent field: a `border` stroke, `radius/sm2`, no fill,
  /// and a `primary` stroke when focused.
  ///
  /// The theme's own `enabledBorder` and `focusedBorder` win over `border`, so
  /// all three are set here.
  static InputDecoration outlined(
    ColorScheme colorScheme, {
    String? hintText,
    Widget? prefixIcon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: AppShapes.radiusSm2Border,
      borderSide: BorderSide(color: colorScheme.outline),
    );
    return InputDecoration(
      hintText: hintText,
      prefixIcon: prefixIcon,
      isDense: true,
      filled: false,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: colorScheme.primary),
      ),
    );
  }
}
