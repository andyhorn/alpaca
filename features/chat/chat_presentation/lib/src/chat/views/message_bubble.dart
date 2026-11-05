import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/material.dart';

/// Renders a single [Message] as a chat bubble.
///
/// User messages align right on the primary container; every other role aligns
/// left on the surface container.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.isStreaming = false,
  });

  final Message message;

  /// Whether this bubble belongs to a response that is still arriving.
  final bool isStreaming;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isUser = message.role == Role.user;
    final background = isUser
        ? colors.primaryContainer
        : colors.surfaceContainerHighest;
    final foreground = isUser
        ? colors.onPrimaryContainer
        : colors.onSurfaceVariant;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _labelFor(message.role),
              style: theme.textTheme.labelSmall?.copyWith(color: foreground),
            ),
            const SizedBox(height: 4),
            if (message.toolCalls case final calls? when calls.isNotEmpty)
              for (final call in calls)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '🛠 ${call.name}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
            if (message.content.isEmpty && isStreaming)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: SizedBox.square(
                  dimension: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else if (message.content.isNotEmpty ||
                message.role != Role.assistant)
              Text(
                message.content,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isUser ? colors.onPrimaryContainer : colors.onSurface,
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _labelFor(Role role) {
    return switch (role) {
      Role.user => 'You',
      Role.assistant => 'Assistant',
      Role.system => 'System',
      Role.tool => 'Tool',
    };
  }
}
