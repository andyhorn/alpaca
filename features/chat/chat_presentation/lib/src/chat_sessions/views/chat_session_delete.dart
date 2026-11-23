import 'package:chat_domain/chat_domain.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// Confirmation dialog shown before a chat session is deleted.
class ChatSessionDelete extends StatelessWidget {
  const ChatSessionDelete({super.key, required this.session});

  final ChatSession session;

  /// Shows the dialog; resolves to true only when the user confirms.
  static Future<bool> show(BuildContext context, ChatSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => ChatSessionDelete(session: session),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final title = session.title.isEmpty ? 'New chat' : session.title;
    return AlertDialog(
      contentPadding: AppSpacing.dialogContent,
      title: const Text('Delete chat?'),
      content: Text(
        '"$title" will be deleted permanently. This cannot be undone.',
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
