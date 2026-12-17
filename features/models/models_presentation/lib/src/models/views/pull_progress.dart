import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

import '../bloc/models.dart';
import 'byte_format.dart';

/// Progress card for the in-flight pull: overall percent, speed, and ETA
/// (D2: byte-based, computed in state by D-2).
class PullProgressView extends StatelessWidget {
  const PullProgressView({super.key, required this.pull});

  final ActivePull pull;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fraction = pull.fractionComplete;
    final statusLine = pull.progress.isFinishing
        ? 'Finishing: waiting for LM Studio to list the model'
        : [
            pull.progress.status ?? 'starting',
            if (pull.speedBytesPerSecond case final speed?)
              formatByteRate(speed),
            if (pull.estimatedTimeRemaining case final eta?) _formatEta(eta),
          ].join(' · ');

    return Card(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.mdLg,
        0,
        AppSpacing.mdLg,
        AppSpacing.sm,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.mdLg,
          AppSpacing.md,
          AppSpacing.mdLg,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Pulling ${pull.modelName}',
              style: theme.textTheme.titleSmall?.copyWith(
                color: AppColors.getTextPrimaryColor(theme.brightness),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(child: LinearProgressIndicator(value: fraction)),
                const SizedBox(width: AppSpacing.md),
                Text(
                  fraction == null
                      ? '…'
                      : '${(fraction * 100).toStringAsFixed(0)}%',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.getTextPrimaryColor(theme.brightness),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              statusLine,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.getTextSecondaryColor(theme.brightness),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Runs on the server. Leaving this screen does not stop the '
              'download.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.getTextTertiaryColor(theme.brightness),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatEta(Duration eta) {
    if (eta.inHours > 0) return '${eta.inHours}h ${eta.inMinutes % 60}m left';
    if (eta.inMinutes > 0) {
      return '${eta.inMinutes}m ${eta.inSeconds % 60}s left';
    }
    return '${eta.inSeconds}s left';
  }
}
