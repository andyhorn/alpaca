import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:ui_kit/ui_kit.dart';

import '../bloc/servers.dart';
import 'server_card.dart';
import 'server_delete_confirmation.dart';
import 'server_edit_dialog.dart';
import '../widgets/server_discovery_screen.dart';

/// The servers screen: the profile list with per-row status and actions,
/// plus the add/edit dialogs and the optional footer slot (S11).
class ServersView extends StatelessWidget {
  const ServersView({
    super.key,
    required this.testConnection,
    required this.repository,
    this.footer,
    this.onOpenPrompts,
  });

  /// Pings the [backendType] server at [url]; powers the edit dialog's
  /// inline test.
  final Future<ConnectionTest> Function({
    required String url,
    required BackendType backendType,
  })
  testConnection;

  /// Repository for server operations
  final ServerRepository repository;

  final Widget? footer;

  /// Opens the system prompt settings for a server id; null hides the
  /// action. The profile list is reloaded after the returned future
  /// completes.
  final Future<void> Function(String serverId)? onOpenPrompts;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServersBloc, ServersState>(
      builder: (context, state) {
        final bloc = context.read<ServersBloc>();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Servers'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
                onPressed: state.isLoading
                    ? null
                    : () => bloc.add(const ServersLoadRequested()),
              ),
              const SizedBox(width: 8),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: state.isLoading ? null : () => _showEditDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Add server'),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (state.error case final error?)
                            _ErrorBanner(
                              message: error,
                              onRetry: () =>
                                  bloc.add(const ServersLoadRequested()),
                            ),
                          _DiscoverySection(repository: repository),
                        ],
                      ),
                    ),
                    _ServerListSliver(
                      state: state,
                      onActivate: (id) => bloc.add(ServerActivateRequested(id)),
                      onTest: (id) => bloc.add(ServerTestRequested(id)),
                      onEdit: (server) =>
                          _showEditDialog(context, server: server),
                      onDelete: (server) =>
                          _confirmDelete(context, bloc, server),
                      onPrompts: onOpenPrompts == null
                          ? null
                          : (id) => _openPrompts(bloc, id),
                    ),
                  ],
                ),
              ),
              if (footer case final widget?) widget,
            ],
          ),
        );
      },
    );
  }

  Future<void> _showEditDialog(BuildContext context, {ServerProfile? server}) {
    return ServerEditDialog.show(
      context,
      profile: server,
      onTest: (url, backendType) =>
          testConnection(url: url, backendType: backendType),
      onSubmitted: (name, url, backendType) {
        final bloc = context.read<ServersBloc>();
        if (server?.id case final id?) {
          bloc.add(ServerEditSubmitted(id: id, name: name, url: url));
        } else {
          bloc.add(
            ServerAddSubmitted(name: name, url: url, backendType: backendType),
          );
        }
      },
    );
  }

  Future<void> _openPrompts(ServersBloc bloc, String serverId) async {
    await onOpenPrompts!(serverId);
    if (!bloc.isClosed) bloc.add(const ServersLoadRequested());
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ServersBloc bloc,
    ServerProfile server,
  ) async {
    final confirmed = await ServerDeleteConfirmation.show(context, server);
    if (confirmed) bloc.add(ServerDeleteConfirmed(server.id));
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colors.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colors.onErrorContainer),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: AppColors.getTextTertiaryColor(theme.brightness),
            ),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section for discovering servers on the local network
class _DiscoverySection extends StatelessWidget {
  final ServerRepository repository;

  const _DiscoverySection({required this.repository});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Discover Servers',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ServerDiscoveryScreen(repository: repository),
        ],
      ),
    );
  }
}

class _ServerListSliver extends StatelessWidget {
  const _ServerListSliver({
    required this.state,
    required this.onActivate,
    required this.onTest,
    required this.onEdit,
    required this.onDelete,
    required this.onPrompts,
  });

  final ServersState state;
  final void Function(String id) onActivate;
  final void Function(String id) onTest;
  final void Function(ServerProfile server) onEdit;
  final void Function(ServerProfile server) onDelete;
  final void Function(String id)? onPrompts;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.servers.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.servers.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: _EmptyState(
          icon: Icons.dns_outlined,
          title: 'No servers yet',
          message: 'Add a server to get started.',
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      sliver: SliverList.builder(
        itemCount: state.servers.length,
        itemBuilder: (context, index) {
          final server = state.servers[index];
          return ServerCard(
            server: server,
            status: state.statuses[server.id] ?? ConnectionStatus.checking,
            isActive: state.isActive(server.id),
            isDeleting: state.deletingId == server.id,
            onActivate: () => onActivate(server.id),
            onTest: () => onTest(server.id),
            onEdit: () => onEdit(server),
            onDelete: () => onDelete(server),
            onPrompts: onPrompts == null ? null : () => onPrompts!(server.id),
          );
        },
      ),
    );
  }
}
