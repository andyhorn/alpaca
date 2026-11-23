import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../commands/commands.dart';

/// The list of slash commands that match the chat input, shown above it.
///
/// Rows never take focus, so the text field keeps the keyboard; the field
/// owns the highlight and the key handling.
class SlashCommandPicker extends StatelessWidget {
  const SlashCommandPicker({
    super.key,
    required this.commands,
    required this.highlightedIndex,
    required this.onHighlighted,
    required this.onSelected,
  });

  /// The matching commands, in picker order.
  final List<SlashCommand> commands;

  /// The index in [commands] of the row Enter would select.
  final int highlightedIndex;

  /// Called with a row's index when the pointer hovers over it.
  final ValueChanged<int> onHighlighted;

  /// Called with the command whose row was tapped or clicked.
  final ValueChanged<SlashCommand> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The picker lives in an overlay, outside the field's subtree; without
    // the shared tap region a click here unfocuses the field on pointer-down
    // and the picker closes before the tap lands.
    return TextFieldTapRegion(
      child: ExcludeFocus(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: AppShapes.radiusMdBorder,
            boxShadow: AppShadows.getElevation(
              2,
              isDark: theme.brightness == Brightness.dark,
            ),
          ),
          child: ClipRRect(
            borderRadius: AppShapes.radiusMdBorder,
            child: Material(
              type: MaterialType.transparency,
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                itemCount: commands.length,
                itemBuilder: (context, index) => _CommandRow(
                  command: commands[index],
                  highlighted: index == highlightedIndex,
                  onHover: () => onHighlighted(index),
                  onTap: () => onSelected(commands[index]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CommandRow extends StatelessWidget {
  const _CommandRow({
    required this.command,
    required this.highlighted,
    required this.onHover,
    required this.onTap,
  });

  final SlashCommand command;
  final bool highlighted;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hint = switch (command) {
      ArgumentCommand(:final argumentHint) => argumentHint,
      _ => null,
    };
    final highlightedColor = colors.onSecondaryContainer;
    final nameColor = highlighted
        ? highlightedColor
        : AppColors.getTextPrimaryColor(theme.brightness);
    final detailColor = highlighted
        ? highlightedColor
        : AppColors.getTextTertiaryColor(theme.brightness);
    return Semantics(
      button: true,
      selected: highlighted,
      child: Material(
        color: highlighted ? colors.secondaryContainer : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onHover: (hovering) {
            if (hovering) onHover();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.mdLg,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      '/${command.name}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: nameColor,
                      ),
                    ),
                    if (hint != null) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        hint,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: detailColor,
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  command.description,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: detailColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
