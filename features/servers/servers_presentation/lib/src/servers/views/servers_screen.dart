import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:servers_domain/servers_domain.dart';

import '../bloc/servers.dart';
import 'servers_view.dart';

/// Entry point for the servers feature: builds its bloc from [repository].
///
/// [onActiveChanged] fires whenever the active profile's (id, url) pair
/// changes between loaded states — activation, a delete-driven switch, a
/// saved URL edit of the active profile, or the first server being added to
/// an empty list — so the app can reload its dependencies in place without
/// resetting navigation (S10).
class ServersScreen extends StatelessWidget {
  const ServersScreen({
    super.key,
    required this.repository,
    required this.onActiveChanged,
  });

  final ServerRepository repository;

  /// Called after the active profile changes; the app rebuilds its
  /// dependencies.
  final VoidCallback onActiveChanged;

  @override
  Widget build(BuildContext context) {
    final testServerConnection = TestServerConnection(repository);
    final readServerToken = ReadServerToken(repository);
    return BlocProvider(
      create: (context) => ServersBloc(
        listServers: ListServers(repository),
        addServer: AddServer(repository),
        updateServer: UpdateServer(repository),
        deleteServer: DeleteServer(repository),
        getActiveServer: GetActiveServer(repository),
        setActiveServer: SetActiveServer(repository),
        testServerConnection: testServerConnection,
        readServerToken: readServerToken,
        saveServerToken: SaveServerToken(repository),
      )..add(const ServersLoadRequested()),
      child: MultiBlocListener(
        listeners: [
          BlocListener<ServersBloc, ServersState>(
            listenWhen: (previous, next) =>
                next.tokenError != null &&
                previous.tokenError != next.tokenError,
            listener: _showTokenError,
          ),
          BlocListener<ServersBloc, ServersState>(
            listenWhen: (previous, next) =>
                (previous.activeId != null || !previous.isLoading) &&
                _activeProfile(previous) != _activeProfile(next),
            listener: (context, state) => onActiveChanged(),
          ),
        ],
        child: ServersView(
          testConnection: testServerConnection.call,
          readToken: readServerToken.call,
        ),
      ),
    );
  }

  /// Uses the app-level messenger: the screen may remount in the same frame
  /// when the change also switches the active server.
  // A failed Keychain write is easy to miss on a phone, so it stays longer
  // than the default four seconds.
  static const _tokenErrorDuration = Duration(seconds: 10);

  static void _showTokenError(BuildContext context, ServersState state) {
    final message = state.tokenError;
    if (message == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: _tokenErrorDuration),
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
