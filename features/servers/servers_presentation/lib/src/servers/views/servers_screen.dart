import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:servers_domain/servers_domain.dart';

import '../bloc/servers.dart';
import 'servers_view.dart';

/// Entry point for the servers feature: builds its bloc from [repository].
///
/// When the active profile changes (activation, or a delete that forced a
/// new active one), [onActiveChanged] fires so the app can reload its
/// dependencies in place without resetting navigation (S10).
class ServersScreen extends StatelessWidget {
  const ServersScreen({
    super.key,
    required this.repository,
    this.onActiveChanged,
    this.footer,
  });

  final ServerRepository repository;

  /// Called after the active profile changes; the app rebuilds its
  /// dependencies. Absent when the app cannot reload (settings are then
  /// read-only).
  final VoidCallback? onActiveChanged;

  /// An optional widget rendered below the profile list (S11: the app
  /// injects the web-only proxy editor here).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ServersBloc(
        listServers: ListServers(repository),
        addServer: AddServer(repository),
        updateServer: UpdateServer(repository),
        deleteServer: DeleteServer(repository),
        getActiveServer: GetActiveServer(repository),
        setActiveServer: SetActiveServer(repository),
        testServerConnection: TestServerConnection(repository),
      )..add(const ServersLoadRequested()),
      child: BlocListener<ServersBloc, ServersState>(
        // Fires on a transition between two known active ids (activation,
        // or a delete-driven switch), but not on the initial load, where
        // the previous active id is still null.
        listenWhen: (previous, next) {
          if (previous.activeId case final old? when old != next.activeId) {
            return true;
          }
          return false;
        },
        listener: (context, state) => onActiveChanged?.call(),
        child: ServersView(
          testConnection: TestServerConnection(repository).call,
          footer: footer,
        ),
      ),
    );
  }
}
