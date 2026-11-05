import 'package:flutter/material.dart';

import '../bloc/models.dart';
import 'byte_format.dart';

/// Progress card for the in-flight pull: overall percent, speed, ETA, and
/// cancel (D2: byte-based, computed in state by D-2).
class PullProgressView extends StatelessWidget {
  const PullProgressView({
    super.key,
    required this.pull,
    required this.onCancel,
  });

  final ActivePull pull;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fraction = pull.fractionComplete;
    final statusLine = [
      pull.progress.status ?? 'starting',
      if (pull.speedBytesPerSecond case final speed?) formatByteRate(speed),
      if (pull.estimatedTimeRemaining case final eta?) _formatEta(eta),
    ].join(' · ');

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Pulling ${pull.modelName}',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(value: fraction),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        fraction == null
                            ? '…'
                            : '${(fraction * 100).toStringAsFixed(0)}%',
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    statusLine,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(onPressed: onCancel, child: const Text('Cancel')),
          ],
        ),
      ),
    );
  }

  static String _formatEta(Duration eta) {
    if (eta.inHours > 0) return '${eta.inHours}h ${eta.inMinutes % 60}m left';
    if (eta.inMinutes > 0) return '${eta.inMinutes}m ${eta.inSeconds % 60}s left';
    return '${eta.inSeconds}s left';
  }
}
