import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:servers_presentation/servers_presentation.dart';
import 'package:ui_kit/ui_kit.dart';

/// Server discovery section. [repository] is the discovery source: a scan
/// only starts when the user taps the button.
class ServerDiscoveryScreen extends StatelessWidget {
  final ServerRepository repository;

  const ServerDiscoveryScreen({required this.repository, super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ServerDiscoveryBloc(repository),
      child: const ServerDiscoveryView(),
    );
  }
}

/// Main view for server discovery
class ServerDiscoveryView extends StatelessWidget {
  const ServerDiscoveryView({super.key});

  /// Results scroll past this height, or past this share of the screen on a
  /// short one, so a busy network cannot push the saved servers off screen.
  static const double _maxResultsHeight = 240;
  static const double _maxResultsScreenShare = 0.3;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServerDiscoveryBloc, ServerDiscoveryState>(
      builder: (context, state) {
        final bloc = context.read<ServerDiscoveryBloc>();
        final maxResultsHeight = min(
          _maxResultsHeight,
          MediaQuery.sizeOf(context).height * _maxResultsScreenShare,
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: AppButtonStyles.secondary(
                      Theme.of(context).colorScheme,
                    ),
                    onPressed: () => bloc.add(const DiscoveryStarted()),
                    child: const Text('Discover Servers'),
                  ),
                ),
                if (state.isLoading)
                  IconButton(
                    tooltip: 'Cancel discovery',
                    icon: const Icon(Icons.cancel),
                    onPressed: () => bloc.add(const DiscoveryCancelled()),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (state.error case final error?) ...[
              Text(
                error,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (state.discoveredServers.isEmpty)
              if (state.hasScanned)
                Text(
                  state.isLoading ? 'Scanning...' : 'No servers discovered',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.getTextSecondaryColor(
                      Theme.of(context).brightness,
                    ),
                  ),
                )
              else
                const SizedBox.shrink()
            else
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxResultsHeight),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: state.discoveredServers.length,
                  itemBuilder: (context, index) {
                    final server = state.discoveredServers[index];
                    return DiscoveredServerCard(
                      server: server,
                      onAdd: () => bloc.add(ServerAddRequested(server)),
                      isAdding: state.isAdding,
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Card for displaying a discovered server: its address and version, with an
/// `Add` button when it is LM Studio.
class DiscoveredServerCard extends StatelessWidget {
  final DiscoveredServer server;
  final VoidCallback onAdd;
  final bool isAdding;

  const DiscoveredServerCard({
    required this.server,
    required this.onAdd,
    required this.isAdding,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mdLg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(child: _DiscoveredServerInfo(server: server)),
            const SizedBox(width: AppSpacing.md),
            if (server.isLmStudio)
              ElevatedButton(
                onPressed: isAdding ? null : onAdd,
                child: isAdding
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Add'),
              )
            else
              Text(
                'Not LM Studio',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.getTextTertiaryColor(theme.brightness),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The host, then version and latency (or the error) beneath it.
class _DiscoveredServerInfo extends StatelessWidget {
  const _DiscoveredServerInfo({required this.server});

  final DiscoveredServer server;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detailStyle = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.getTextSecondaryColor(theme.brightness),
    );
    final details = [
      if (server.error != null)
        'Error: ${server.error}'
      else if (server.isLmStudio) ...[
        'Version: ${server.version}',
        if (server.latency case final latency?)
          'Latency: ${latency.inMilliseconds}ms',
      ] else
        'Scanning...',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          server.host,
          style: theme.textTheme.titleMedium?.copyWith(
            color: AppColors.getTextPrimaryColor(theme.brightness),
          ),
        ),
        for (final line in details) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(line, style: detailStyle),
        ],
      ],
    );
  }
}
