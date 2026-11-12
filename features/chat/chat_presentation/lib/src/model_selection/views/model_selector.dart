import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Dropdown that picks the model used for the conversation.
///
/// Each option lists the model name with its details — parameter size,
/// quantization, and download size, when the server reported them. Renders
/// nothing when the server reported no models.
class ModelSelector extends StatelessWidget {
  const ModelSelector({
    super.key,
    required this.models,
    required this.selectedModel,
    required this.onSelected,
    this.enabled = true,
  });

  final List<OllamaModel> models;
  final String? selectedModel;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (models.isEmpty) return const SizedBox.shrink();
    final names = [for (final model in models) model.name];
    final value = names.contains(selectedModel) ? selectedModel : null;

    return SizedBox(
      width: 120,
      child: MenuAnchor(
        style: const MenuStyle(
          minimumSize: WidgetStatePropertyAll(Size(220, 0)),
        ),
        menuChildren: [
          for (final model in models)
            MenuItemButton(
              onPressed: () => onSelected(model.name),
              trailingIcon: model.name == value
                  ? const Icon(Icons.check, size: 18)
                  : null,
              child: _ModelOption(
                name: model.name,
                details: _detailsLine(model),
              ),
            ),
        ],
        builder: (context, controller, _) => _ModelButton(
          label: value,
          onPressed: enabled
              ? () => controller.isOpen ? controller.close() : controller.open()
              : null,
        ),
      ),
    );
  }

  /// The human-readable detail line: "8B · Q4_K_M · 4.7 GB".
  static String? _detailsLine(OllamaModel model) {
    final parts = [
      if (model.details?.parameterSize case final parameterSize?
          when parameterSize.isNotEmpty)
        parameterSize,
      if (model.details?.quantizationLevel case final quantization?
          when quantization.isNotEmpty)
        quantization,
      if (model.size > 0) _formatSize(model.size),
    ];
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }

  static String _formatSize(int bytes) {
    final gib = bytes / (1024 * 1024 * 1024);
    if (gib >= 1) return '${gib.toStringAsFixed(1)} GB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(0)} MB';
  }
}

class _ModelButton extends StatelessWidget {
  const _ModelButton({required this.label, required this.onPressed});

  final String? label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconColor = onPressed == null
        ? AppColors.getTextMutedColor(theme.brightness)
        : AppColors.getTextSecondaryColor(theme.brightness);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label ?? 'Select model',
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            Icon(Icons.arrow_drop_down, size: 20, color: iconColor),
          ],
        ),
      ),
    );
  }
}

class _ModelOption extends StatelessWidget {
  const _ModelOption({required this.name, required this.details});

  final String name;
  final String? details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name, overflow: TextOverflow.ellipsis),
        if (details case final details?)
          Text(
            details,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
