import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Renders a single [Message] as a chat bubble.
///
/// User messages align right on the primary container; every other role aligns
/// left on the surface with a border stroke.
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
    final background = isUser ? colors.primaryContainer : colors.surface;
    final foreground = isUser
        ? colors.onPrimaryContainer
        : AppColors.getTextPrimaryColor(theme.brightness);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: background,
          border: isUser ? null : Border.all(color: colors.outline),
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
            if (message.thinking case final thinking? when thinking.isNotEmpty)
              _ThinkingSection(
                text: thinking,
                startExpanded: message.content.isEmpty,
              ),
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
                style: theme.textTheme.bodyMedium?.copyWith(color: foreground),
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

/// Collapsible rendering of a model's reasoning trace. Starts expanded while
/// the thinking is all the message contains, so a thinking-only turn is never
/// blank.
class _ThinkingSection extends StatefulWidget {
  const _ThinkingSection({required this.text, required this.startExpanded});

  final String text;
  final bool startExpanded;

  @override
  State<_ThinkingSection> createState() => _ThinkingSectionState();
}

class _ThinkingSectionState extends State<_ThinkingSection> {
  late bool _expanded = widget.startExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.psychology_outlined,
                  size: 14,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  'Thought process',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  size: 16,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        if (_expanded)
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 4),
            child: Text(
              widget.text,
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
