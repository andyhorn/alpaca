import 'package:chat_domain/chat_domain.dart';
import 'package:material_ui/material_ui.dart';

import 'relative_time.dart';

/// One stored conversation: its title, model, and relative time, plus a
/// delete action.
class ChatSessionCard extends StatelessWidget {
  const ChatSessionCard({
    super.key,
    required this.session,
    required this.onOpen,
    required this.onDelete,
  });

  final ChatSession session;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      title: Text(session.title.isEmpty ? 'New chat' : session.title),
      subtitle: Text(
        '${session.model} · '
        '${relativeTime(session.updatedAt ?? session.createdAt)}',
      ),
      onTap: onOpen,
      trailing: PopupMenuButton<String>(
        tooltip: 'Chat options',
        onSelected: (_) => onDelete(),
        itemBuilder: (context) => const [
          PopupMenuItem(value: 'delete', child: Text('Delete')),
        ],
      ),
    );
  }
}
