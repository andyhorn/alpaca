import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../bloc/chat.dart';
import 'conversation_status.dart';

const _unknownWindow = 'Unknown (model not loaded)';
const _unreportedUsage = 'Not reported by server';

/// Shows the details of a conversation: model, server, message and tool call
/// counts, timestamps, token totals, and how much of the context window the
/// last reply used.
class StatusDialog extends StatefulWidget {
  const StatusDialog({
    super.key,
    required this.state,
    required this.loadContextLength,
  });

  /// The conversation to describe, as it was when the dialog opened.
  final ChatState state;

  /// Reads the context window of the selected model; called once. A null
  /// result or a thrown error reads as unknown.
  final Future<int?> Function() loadContextLength;

  @override
  State<StatusDialog> createState() => _StatusDialogState();
}

class _StatusDialogState extends State<StatusDialog> {
  late final Future<int?> _contextLength = _load();

  Future<int?> _load() async {
    try {
      return await widget.loadContextLength();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final status = ConversationStatus.fromMessages(state.messages);
    final localizations = MaterialLocalizations.of(context);
    final tokens = status.tokenTotals;
    final lastUsage = status.lastAssistantUsage;
    final used = lastUsage == null
        ? null
        : (lastUsage.promptTokens ?? 0) + (lastUsage.completionTokens ?? 0);
    final created = state.createdAt;
    final updated = status.updatedAt;

    return AlertDialog(
      contentPadding: AppSpacing.dialogContent,
      title: const Text('Conversation status'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StatusRow(label: 'Model', value: state.selectedModel ?? 'None'),
            _StatusRow(
              label: 'Server',
              value: state.serverUrl ?? 'Current server',
            ),
            _StatusRow(label: 'Messages', value: _describeMessages(status)),
            _StatusRow(label: 'Tool calls', value: _describeToolCalls(status)),
            _StatusRow(
              label: 'Created',
              value: created == null
                  ? 'Unknown'
                  : _formatDateTime(localizations, created),
            ),
            _StatusRow(
              label: 'Updated',
              value: updated == null
                  ? 'Unknown'
                  : _formatDateTime(localizations, updated),
            ),
            _StatusRow(
              label: 'Tokens',
              value: tokens == null
                  ? 'Not reported'
                  : '${localizations.formatDecimal(tokens.prompt)} prompt · '
                        '${localizations.formatDecimal(tokens.completion)} '
                        'completion processed',
            ),
            FutureBuilder<int?>(
              future: _contextLength,
              builder: (context, snapshot) => _ContextRow(
                isLoading: snapshot.connectionState != ConnectionState.done,
                used: used,
                window: snapshot.data,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }

  static String _describeMessages(ConversationStatus status) {
    final noun = status.replyCount == 1 ? 'reply' : 'replies';
    return '${status.sentCount} sent · ${status.replyCount} $noun';
  }

  static String _describeToolCalls(ConversationStatus status) {
    if (status.toolCallCounts.isEmpty) return 'None';
    final calls = [
      for (final entry in status.toolCallCounts.entries)
        '${entry.key} ×${entry.value}',
    ].join(', ');
    final failed = status.failedToolResults;
    return failed == 0 ? calls : '$calls · $failed failed';
  }

  static String _formatDateTime(
    MaterialLocalizations localizations,
    DateTime time,
  ) {
    final local = time.toLocal();
    final date = localizations.formatMediumDate(local);
    final clock = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(local));
    return '$date, $clock';
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, this.value, this.child})
    : assert((value == null) != (child == null));

  final String label;
  final String? value;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.getTextSecondaryColor(theme.brightness),
              ),
            ),
          ),
          Expanded(
            child:
                child ??
                Text(
                  value!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.getTextPrimaryColor(theme.brightness),
                  ),
                ),
          ),
        ],
      ),
    );
  }
}

class _ContextRow extends StatelessWidget {
  const _ContextRow({
    required this.isLoading,
    required this.used,
    required this.window,
  });

  final bool isLoading;
  final int? used;
  final int? window;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const _StatusRow(
        label: 'Context',
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    final localizations = MaterialLocalizations.of(context);
    String grouped(int value) => localizations.formatDecimal(value);
    final used = this.used;
    final window = this.window;
    final text = switch ((used, window)) {
      (final used?, final window?) =>
        '${grouped(used)} / ${grouped(window)} tokens',
      (final used?, null) => '${grouped(used)} tokens · $_unknownWindow',
      (null, final window?) =>
        '$_unreportedUsage · ${grouped(window)} token window',
      (null, null) => '$_unreportedUsage · $_unknownWindow',
    };
    final theme = Theme.of(context);
    return _StatusRow(
      label: 'Context',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.getTextPrimaryColor(theme.brightness),
            ),
          ),
          if (used != null && window != null && window > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            LinearProgressIndicator(
              value: (used / window).clamp(0.0, 1.0),
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
          ],
        ],
      ),
    );
  }
}
