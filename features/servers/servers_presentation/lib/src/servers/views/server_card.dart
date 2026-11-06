import 'package:flutter/material.dart';
import 'package:servers_domain/servers_domain.dart';

import '../bloc/servers.dart';

/// One saved server: its address, connection status, and row actions.
class ServerCard extends StatelessWidget {
  const ServerCard({
    super.key,
    required this.server,
    required this.status,
    required this.isActive,
    required this.isDeleting,
    required this.onActivate,
    required this.onTest,
    required this.onEdit,
    required this.onDelete,
    this.onPrompts,
  });

  final ServerProfile server;
  final ConnectionStatus status;
  final bool isActive;

  /// Whether this row's confirmed delete is in flight.
  final bool isDeleting;

  final VoidCallback onActivate;
  final VoidCallback onTest;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  /// Opens the system prompt settings; the action is hidden when null.
  final VoidCallback? onPrompts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final urlStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        leading: isActive
            ? Icon(Icons.check_circle, color: theme.colorScheme.primary)
            : IconButton(
                tooltip: 'Set as active server',
                icon: const Icon(Icons.bolt_outlined),
                onPressed: onActivate,
              ),
        title: Row(
          children: [
            Expanded(child: Text(server.name)),
            if (isActive) const _ActiveChip(),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(server.url, style: urlStyle, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            _StatusLine(status: status, backendLabel: server.backendType.label),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Retest connection',
              icon: const Icon(Icons.refresh),
              onPressed: status.isChecking ? null : onTest,
            ),
            if (onPrompts case final onPrompts?)
              IconButton(
                tooltip: 'System prompt',
                icon: const Icon(Icons.chat_outlined),
                onPressed: onPrompts,
              ),
            IconButton(
              tooltip: 'Edit server',
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
            if (isDeleting)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              IconButton(
                tooltip: 'Delete server',
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

class _ActiveChip extends StatelessWidget {
  const _ActiveChip();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Active',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.onPrimaryContainer,
            ),
      ),
    );
  }
}

/// "Ollama 0.40.11 · 23 ms" on success, the client's own message on failure,
/// and a spinner while checking (S9: no third copy of the error text).
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.status, required this.backendLabel});

  final ConnectionStatus status;
  final String backendLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    if (status.isChecking) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 6),
          Text('Testing…', style: style),
        ],
      );
    }

    if (status.test case final test? when test.reachable) {
      final latency = test.latency?.inMilliseconds ?? 0;
      return Row(
        mainAxisSize: MainAxisSize.max,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 14,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              '$backendLabel ${test.version} · $latency ms',
              style: style,
            ),
          ),
        ],
      );
    }
    if (status.test case final test?) {
      return Row(
        mainAxisSize: MainAxisSize.max,
        children: [
          Icon(Icons.error_outline, size: 14, color: theme.colorScheme.error),
          const SizedBox(width: 4),
          Expanded(
            child: Text(test.error ?? 'Connection failed', style: style),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}
