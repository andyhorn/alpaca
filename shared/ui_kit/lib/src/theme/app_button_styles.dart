import 'package:material_ui/material_ui.dart';

/// Button styles that the Material themes have no slot for.
class AppButtonStyles {
  const AppButtonStyles._();

  /// The design's Secondary button: a [FilledButton] with the secondary
  /// container fill, the border stroke and the on-secondary-container label.
  ///
  /// Pass it as `style` so the primary [FilledButton] theme stays unchanged.
  static ButtonStyle secondary(ColorScheme colorScheme) {
    return FilledButton.styleFrom(
      backgroundColor: colorScheme.secondaryContainer,
      foregroundColor: colorScheme.onSecondaryContainer,
      side: BorderSide(color: colorScheme.outline),
    );
  }
}
