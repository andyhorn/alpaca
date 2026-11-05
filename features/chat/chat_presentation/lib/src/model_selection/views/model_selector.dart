import 'package:flutter/material.dart';

/// Dropdown that picks the model used for the conversation.
///
/// Renders nothing when the server reported no models.
class ModelSelector extends StatelessWidget {
  const ModelSelector({
    super.key,
    required this.models,
    required this.selectedModel,
    required this.onSelected,
    this.enabled = true,
  });

  final List<String> models;
  final String? selectedModel;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (models.isEmpty) return const SizedBox.shrink();
    final value = models.contains(selectedModel) ? selectedModel : null;

    return SizedBox(
      width: 160,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: const Text('Select model', overflow: TextOverflow.ellipsis),
          borderRadius: BorderRadius.circular(12),
          items: [
            for (final model in models)
              DropdownMenuItem(
                value: model,
                child: Text(model, overflow: TextOverflow.ellipsis),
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
}
