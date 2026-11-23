import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:servers_domain/servers_domain.dart';

/// Confirmation dialog shown before a server profile is deleted.
class ServerDeleteConfirmation extends StatelessWidget {
  const ServerDeleteConfirmation({super.key, required this.server});

  final ServerProfile server;

  /// Shows the dialog; resolves to true only when the user confirms.
  static Future<bool> show(BuildContext context, ServerProfile server) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => ServerDeleteConfirmation(server: server),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: AppSpacing.dialogContent,
      title: const Text('Delete server?'),
      content: Text(
        '"${server.name}" (${server.url}) will be removed from this app. '
        'The server itself is not affected.',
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
