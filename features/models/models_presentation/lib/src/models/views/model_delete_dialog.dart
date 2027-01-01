import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Asks the user to confirm deleting a downloaded model.
///
/// The dialog names the model and warns that its files will be removed.
/// Resolves to true only when the user confirms; cancel (or dismissing the
/// dialog) resolves to false and makes no backend call.
class ModelDeleteDialog extends StatelessWidget {
  const ModelDeleteDialog({super.key, required this.modelName});

  final String modelName;

  /// Shows the dialog; resolves to true only when the user confirms.
  static Future<bool> show(BuildContext context, String modelName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => ModelDeleteDialog(modelName: modelName),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: AppSpacing.dialogContent,
      title: const Text('Delete model?'),
      content: Text(
        '"$modelName" will be deleted from this server. Its downloaded '
        'files will be removed and it cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    );
  }
}
