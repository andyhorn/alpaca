import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:servers_domain/servers_domain.dart';

import '../bloc/servers.dart';
import 'servers_view.dart';

/// Entry point for the servers feature: builds its bloc from [repository].
///
/// [onActiveChanged] fires whenever the active profile's (id, url) pair
/// changes between loaded states — activation, a delete-driven switch, or a
/// saved URL edit of the active profile — so the app can reload its
/// dependencies in place without resetting navigation (S10).
class ServersScreen extends StatelessWidget {
  const ServersScreen({
    super.key,
    required this.repository,
    required this.onActiveChanged,
    this.footer,
    this.onOpenPrompts,
  });

  final ServerRepository repository;

  /// Called after the active profile changes; the app rebuilds its
  /// dependencies.
  final VoidCallback onActiveChanged;

  /// An optional widget rendered below the profile list (S11: the app
  /// injects the web-only proxy editor here).
  final Widget? footer;

  /// Opens the system prompt settings for a server id. When null, cards
  /// hide the action. The servers list is reloaded once the future
  /// completes.
  final Future<void> Function(String serverId)? onOpenPrompts;

  @override
  Widget build(BuildContext context) {
    final testServerConnection = TestServerConnection(repository);
    return BlocProvider(
      create: (context) => ServersBloc(
        listServers: ListServers(repository),
        addServer: AddServer(repository),
        updateServer: UpdateServer(repository),
        deleteServer: DeleteServer(repository),
        getActiveServer: GetActiveServer(repository),
        setActiveServer: SetActiveServer(repository),
        testServerConnection: testServerConnection,
      )..add(const ServersLoadRequested()),
      child: BlocListener<ServersBloc, ServersState>(
        listenWhen: (previous, next) =>
            previous.activeId != null &&
            _activeProfile(previous) != _activeProfile(next),
        listener: (context, state) => onActiveChanged(),
        child: ServersView(
          testConnection: testServerConnection.call,
          repository: repository,
          footer: footer,
          onOpenPrompts: onOpenPrompts,
        ),
      ),
    );
  }

  /// The (id, url) pair of the active profile; `(activeId, null)` when the
  /// active profile is not (yet) among [state]'s servers.
  static (String?, String?) _activeProfile(ServersState state) {
    for (final server in state.servers) {
      if (server.id == state.activeId) {
        return (server.id, server.url);
      }
    }
    return (state.activeId, null);
  }
}
