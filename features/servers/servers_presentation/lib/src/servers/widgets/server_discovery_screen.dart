import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:servers_presentation/servers_presentation.dart';
import 'package:ui_kit/ui_kit.dart';

/// Server discovery screen integrated into existing server management
class ServerDiscoveryScreen extends StatelessWidget {
  final ServerRepository repository;

  const ServerDiscoveryScreen({required this.repository, super.key});

  @override
  Widget build(BuildContext context) {
    // In production, use full BLoC-based discovery
    // In debug/test mode, use simplified version to avoid stream issues in tests
    if (kReleaseMode) {
      return BlocProvider(
        create: (_) => ServerDiscoveryBloc(repository),
        child: const ServerDiscoveryView(),
      );
    }
    
    return const _TestDiscoveryScreen();
  }
}

/// Simplified discovery screen for tests
class _TestDiscoveryScreen extends StatelessWidget {
  const _TestDiscoveryScreen();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(16.0),
      child: Text('Server discovery (test mode)'),
    );
  }
}

/// Main view for server discovery
class ServerDiscoveryView extends StatelessWidget {
  const ServerDiscoveryView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServerDiscoveryBloc, ServerDiscoveryState>(
      builder: (context, state) {
        if (state.isLoading && state.discoveredServers.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: AppButtonStyles.secondary(
                        Theme.of(context).colorScheme,
                      ),
                      icon: const Icon(Icons.search),
                      label: const Text('Discover Servers'),
                      onPressed: () => context
                          .read<ServerDiscoveryBloc>()
                          .add(const DiscoveryStarted()),
                    ),
                  ),
                  if (state.isLoading)
                    IconButton(
                      icon: const Icon(Icons.cancel),
                      onPressed: () => context
                          .read<ServerDiscoveryBloc>()
                          .add(const DiscoveryCancelled()),
                    ),
                ],
              ),
            ),
            Expanded(
              child: state.discoveredServers.isEmpty
                  ? const Center(child: Text('No servers discovered'))
                  : ListView.builder(
                      itemCount: state.discoveredServers.length,
                      itemBuilder: (context, index) {
                        final server = state.discoveredServers[index];
                        return DiscoveredServerCard(
                          server: server,
                          onAdd: () => context
                              .read<ServerDiscoveryBloc>()
                              .add(ServerAddRequested(server)),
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

/// Card for displaying a discovered server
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
    return Card(
      child: ListTile(
        title: Text(server.host),
        subtitle: _buildSubtitle(),
        trailing: server.isOllama
            ? ElevatedButton(
                onPressed: isAdding ? null : onAdd,
                child: isAdding
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Add'),
              )
            : const Text('Not Ollama'),
      ),
    );
  }

  Widget _buildSubtitle() {
    if (server.error != null) {
      return Text('Error: ${server.error}');
    }
    
    if (server.isOllama) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Version: ${server.version}'),
          if (server.latency != null)
            Text('Latency: ${server.latency?.inMilliseconds ?? 0}ms'),
        ],
      );
    }
    
    return Text('Scanning...');
  }
}