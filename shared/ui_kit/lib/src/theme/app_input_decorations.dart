import 'package:flutter/material.dart';

import '../shapes/app_shapes.dart';

/// Input decorations that the Material themes have no slot for.
class AppInputDecorations {
  const AppInputDecorations._();

  /// The design's transparent field: a `border` stroke, `radius/sm2`, no fill,
  /// and a `primary` stroke when focused.
  ///
  /// The theme's own `enabledBorder` and `focusedBorder` win over `border`, so
  /// all three are set here. The design shows no disabled or error state for
  /// this field, so the theme's `disabledBorder` and error borders still apply.
  static InputDecoration outlined(
    ColorScheme colorScheme, {
    String? hintText,
    Widget? prefixIcon,
    String? labelText,
    String? helperText,
    String? errorText,
  }) {
    final border = OutlineInputBorder(
      borderRadius: AppShapes.radiusSm2Border,
      borderSide: BorderSide(color: colorScheme.outline),
    );
    return InputDecoration(
      hintText: hintText,
      prefixIcon: prefixIcon,
      labelText: labelText,
      helperText: helperText,
      errorText: errorText,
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
