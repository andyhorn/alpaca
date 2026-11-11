import 'package:flutter/material.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:ui_kit/ui_kit.dart';

import '../bloc/servers.dart';
import 'connection_summary.dart';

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
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        // The 48 px targets carry their own inset, so the side padding shrinks
        // by that inset to keep the icons where the design puts them.
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.xs / 2,
          AppSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ServerCardLeading(isActive: isActive, onActivate: onActivate),
            Expanded(
              child: _ServerCardInfo(
                server: server,
                status: status,
                isActive: isActive,
              ),
            ),
            _ServerCardActions(
              isChecking: status.isChecking,
              isDeleting: isDeleting,
              onTest: onTest,
              onEdit: onEdit,
              onDelete: onDelete,
              onPrompts: onPrompts,
            ),
          ],
        ),
      ),
    );
  }
}

/// The active check mark, or the button that makes this server active.
class _ServerCardLeading extends StatelessWidget {
  const _ServerCardLeading({required this.isActive, required this.onActivate});

  final bool isActive;
  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (isActive) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Icon(Icons.check_circle, color: theme.colorScheme.primary),
      );
    }
    return IconButton(
      tooltip: 'Set as active server',
      color: AppColors.getTextTertiaryColor(theme.brightness),
      icon: const Icon(Icons.bolt_outlined),
      onPressed: onActivate,
    );
  }
}

/// The server's name, address and connection status.
class _ServerCardInfo extends StatelessWidget {
  const _ServerCardInfo({
    required this.server,
    required this.status,
    required this.isActive,
  });

  final ServerProfile server;
  final ConnectionStatus status;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              server.name,
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.getTextPrimaryColor(brightness),
              ),
            ),
            if (isActive) const _ActiveChip(),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          server.url,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.getTextTertiaryColor(brightness),
          ),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.xs),
        _StatusLine(status: status, backendType: server.backendType),
      ],
    );
  }
}

enum _MenuAction { retest, prompts, delete }

/// Edit inline, with retest, system prompt and delete in a ⋮ menu; a spinner
/// replaces the menu while a delete is in flight.
class _ServerCardActions extends StatelessWidget {
  const _ServerCardActions({
    required this.isChecking,
    required this.isDeleting,
    required this.onTest,
    required this.onEdit,
    required this.onDelete,
    required this.onPrompts,
  });

  final bool isChecking;
  final bool isDeleting;
  final VoidCallback onTest;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onPrompts;

  @override
  Widget build(BuildContext context) {
    final iconColor = AppColors.getTextSecondaryColor(
      Theme.of(context).brightness,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Edit server',
          iconSize: 20,
          color: iconColor,
          icon: const Icon(Icons.edit_outlined),
          onPressed: onEdit,
        ),
        if (isDeleting)
          const Padding(
            padding: EdgeInsets.all(14),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else
          PopupMenuButton<_MenuAction>(
            tooltip: 'More actions',
            iconSize: 20,
            iconColor: iconColor,
            icon: const Icon(Icons.more_vert),
            onSelected: (action) => switch (action) {
              _MenuAction.retest => onTest(),
              _MenuAction.prompts => onPrompts?.call(),
              _MenuAction.delete => onDelete(),
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _MenuAction.retest,
                enabled: !isChecking,
                child: const Text('Retest connection'),
              ),
              if (onPrompts != null)
                const PopupMenuItem(
                  value: _MenuAction.prompts,
                  child: Text('System prompt'),
                ),
              const PopupMenuItem(
                value: _MenuAction.delete,
                child: Text('Delete server'),
              ),
            ],
          ),
      ],
    );
  }
}

class _ActiveChip extends StatelessWidget {
  const _ActiveChip();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Active',
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: colors.onPrimaryContainer),
      ),
    );
  }
}

/// "Ollama 0.40.11 · 23 ms" (or "LM Studio · 23 ms") on success, the
/// client's own message on failure, and a spinner while checking (S9: no
/// third copy of the error text).
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.status, required this.backendType});

  final ConnectionStatus status;
  final BackendType backendType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.getTextSecondaryColor(theme.brightness),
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
            child: Text(connectionSummary(test, backendType), style: style),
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
            child: Text(
              test.error ?? 'Connection failed',
              style: style?.copyWith(color: theme.colorScheme.error),
            ),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}
