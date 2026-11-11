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
    final theme = Theme.of(context);
    final names = [for (final model in models) model.name];
    final value = names.contains(selectedModel) ? selectedModel : null;

    return SizedBox(
      width: 120,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          iconSize: 20,
          iconEnabledColor: AppColors.getTextSecondaryColor(theme.brightness),
          iconDisabledColor: AppColors.getTextMutedColor(theme.brightness),
          hint: const Text('Select model', overflow: TextOverflow.ellipsis),
          borderRadius: BorderRadius.circular(12),
          selectedItemBuilder: (context) => [
            for (final name in names)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(name, overflow: TextOverflow.ellipsis),
              ),
          ],
          items: [
            for (final model in models)
              DropdownMenuItem(
                value: model.name,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(model.name, overflow: TextOverflow.ellipsis),
                    if (_detailsLine(model) case final details?)
                      Text(
                        details,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
          ],
          onChanged: enabled
              ? (name) {
                  if (name != null) onSelected(name);
                }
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
