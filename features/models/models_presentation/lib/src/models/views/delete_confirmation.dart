import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// Confirmation dialog shown before a model is deleted (D-5).
class DeleteConfirmation extends StatelessWidget {
  const DeleteConfirmation({super.key, required this.modelName});

  final String modelName;

  /// Shows the dialog; resolves to true only when the user confirms.
  static Future<bool> show(BuildContext context, String modelName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => DeleteConfirmation(modelName: modelName),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: AppSpacing.dialogContent,
      title: const Text('Delete model?'),
      content: Text(
        '"$modelName" will be deleted from the server. This cannot be undone.',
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
