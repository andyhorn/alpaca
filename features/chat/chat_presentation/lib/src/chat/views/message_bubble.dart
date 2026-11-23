import 'package:chat_domain/chat_domain.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:ui_kit/ui_kit.dart';

/// Renders a [Message], or a whole turn of them, as one chat bubble.
///
/// User messages align right on the primary container; every other role aligns
/// left on the surface with a border stroke.
class MessageBubble extends StatelessWidget {
  MessageBubble({
    super.key,
    required Message message,
    this.isStreaming = false,
    this.toolResults = const {},
  }) : messages = [message];

  /// A bubble for a run of consecutive messages, such as an assistant reply
  /// that calls tools before it answers. Parts render in message order under
  /// the role of the first message.
  const MessageBubble.turn({
    super.key,
    required this.messages,
    this.isStreaming = false,
    this.toolResults = const {},
  });

  final List<Message> messages;

  /// Results of the messages' tool calls, keyed by tool call id. A call with a
  /// result renders as a collapsible section under the tool's name.
  final Map<String, String> toolResults;

  /// Whether this bubble belongs to a response that is still arriving.
  final bool isStreaming;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final role = messages.first.role;
    final isUser = role == Role.user;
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
              _labelFor(role),
              style: theme.textTheme.labelSmall?.copyWith(color: foreground),
            ),
            const SizedBox(height: 4),
            for (final (index, message) in messages.indexed)
              _MessageParts(
                message: message,
                toolResults: toolResults,
                color: foreground,
                isStreaming: isStreaming && index == messages.length - 1,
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

/// The sections of one message inside a bubble: its thinking, tool calls, and
/// body.
class _MessageParts extends StatelessWidget {
  const _MessageParts({
    required this.message,
    required this.toolResults,
    required this.color,
    required this.isStreaming,
  });

  final Message message;
  final Map<String, String> toolResults;
  final Color color;
  final bool isStreaming;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.thinking case final thinking? when thinking.isNotEmpty)
          _CollapsibleSection(
            icon: Icons.psychology_outlined,
            label: 'Thought process',
            text: thinking,
            italic: true,
          ),
        if (message.toolCalls case final calls? when calls.isNotEmpty)
          for (final call in calls)
            if (toolResults[call.id] case final result?)
              _CollapsibleSection(
                icon: Icons.build_outlined,
                label: call.name,
                text: result,
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '🛠 ${call.name}',
                  style: theme.textTheme.labelSmall?.copyWith(color: color),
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
        else if (message.role == Role.tool)
          _CollapsibleSection(
            icon: Icons.build_outlined,
            label: 'Tool result',
            text: message.content,
          )
        else if (message.content.isNotEmpty || message.role != Role.assistant)
          _MessageText(content: message.content, color: color),
        if (message.stopped) const _StoppedLabel(),
      ],
    );
  }
}

/// Marks a reply the user cut short.
class _StoppedLabel extends StatelessWidget {
  const _StoppedLabel();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        'Stopped',
        style: theme.textTheme.labelSmall?.copyWith(
          color: AppColors.getTextSecondaryColor(theme.brightness),
        ),
      ),
    );
  }
}

/// A bubble's body text, rendered as Markdown.
class _MessageText extends StatelessWidget {
  const _MessageText({required this.content, required this.color});

  final String content;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(color: color);
    final codeStyle = bodyStyle?.copyWith(fontFamily: AppFonts.mono);
    
    // Create a custom style sheet that doesn't rely on Theme.of(context)
    final styleSheet = MarkdownStyleSheet(
      p: bodyStyle,
      listBullet: bodyStyle,
      code: codeStyle?.copyWith(
        backgroundColor: AppColors.surfaceContainerHighest,
      ),
      codeblockDecoration: BoxDecoration(
        color: AppColors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
    );
    
    return MarkdownBody(data: content, styleSheet: styleSheet);
  }
}

/// A labelled body of text that stays collapsed until the user opens it.
class _CollapsibleSection extends StatefulWidget {
  const _CollapsibleSection({
    required this.icon,
    required this.label,
    required this.text,
    this.italic = false,
  });

  final IconData icon;
  final String label;
  final String text;
  final bool italic;

  @override
  State<_CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<_CollapsibleSection> {
  bool _expanded = false;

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
            constraints: const BoxConstraints(minHeight: 30),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icon, size: 14, color: colors.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  widget.label,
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
                fontStyle: widget.italic ? FontStyle.italic : null,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
