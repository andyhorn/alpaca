import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:patch/patch.dart';
import 'package:servers_domain/servers_domain.dart';

import 'servers_event.dart';
import 'servers_state.dart';

/// Owns the servers screen: loading profiles, testing connections (all on
/// load, one on demand), adding/editing/deleting profiles, and switching
/// the active server.
class ServersBloc extends Bloc<ServersEvent, ServersState> {
  ServersBloc({
    required this.listServers,
    required this.addServer,
    required this.updateServer,
    required this.deleteServer,
    required this.getActiveServer,
    required this.setActiveServer,
    required this.testServerConnection,
  }) : super(const ServersState()) {
    on<ServersLoadRequested>(_onLoadRequested);
    on<ServerTestRequested>(_onTestRequested);
    on<ServerSubmitted>(_onSubmitted);
    on<ServerDeleteConfirmed>(_onDeleteConfirmed);
    on<ServerActivateRequested>(_onActivateRequested);
  }

  final ListServers listServers;
  final AddServer addServer;
  final UpdateServer updateServer;
  final DeleteServer deleteServer;
  final GetActiveServer getActiveServer;
  final SetActiveServer setActiveServer;
  final TestServerConnection testServerConnection;

  Future<void> _onLoadRequested(
    ServersLoadRequested event,
    Emitter<ServersState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: const Value(null)));
    try {
      final servers = await listServers();
      final active = await getActiveServer();
      // S8: every profile is pinged on load, in parallel.
      emit(
        state.copyWith(
          isLoading: false,
          servers: servers,
          activeId: Value(active.id),
          statuses: {
            for (final server in servers) server.id: ConnectionStatus.checking,
          },
        ),
      );
      await _testAll(emit);
    } catch (error) {
      emit(state.copyWith(isLoading: false, error: Value(_describe(error))));
    }
  }

  /// Runs a connection test for every profile concurrently (S8).
  Future<void> _testAll(Emitter<ServersState> emit) async {
    await Future.wait([
      for (final server in state.servers)
        _runTest(server.id, server.url, emit),
    ]);
  }

  /// Tests the profiles in [servers] that have no recorded status yet.
  Future<void> _testAllMissing(
    List<ServerProfile> servers,
    Emitter<ServersState> emit,
  ) async {
    final missing = [
      for (final server in servers)
        if (state.statuses[server.id] == null) server,
    ];
    if (missing.isEmpty) return;
    emit(
      state.copyWith(
        statuses: {
          ...state.statuses,
          for (final server in missing) server.id: ConnectionStatus.checking,
        },
      ),
    );
    await Future.wait([
      for (final server in missing) _runTest(server.id, server.url, emit),
    ]);
  }

  /// Pings [url] and records the outcome under [id].
  Future<void> _runTest(
    String id,
    String url,
    Emitter<ServersState> emit,
  ) async {
    try {
      final result = await testServerConnection(url);
      emit(state.copyWith(statuses: _withStatus(id, ConnectionStatus.of(result))));
    } catch (error) {
      // The repository maps connection failures into [ConnectionTest];
      // anything that reaches here is unexpected and still must land in a
      // readable status line.
      emit(
        state.copyWith(
          statuses: _withStatus(
            id,
            ConnectionStatus.of(ConnectionTest.failure(_describe(error))),
          ),
        ),
      );
    }
  }

  Map<String, ConnectionStatus> _withStatus(
    String id,
    ConnectionStatus status,
  ) {
    return {...state.statuses, id: status};
  }

  Future<void> _onTestRequested(
    ServerTestRequested event,
    Emitter<ServersState> emit,
  ) async {
    for (final server in state.servers) {
      if (server.id == event.id) {
        emit(
          state.copyWith(
            statuses: _withStatus(event.id, ConnectionStatus.checking),
          ),
        );
        await _runTest(event.id, server.url, emit);
        return;
      }
    }
  }

  Future<void> _onSubmitted(
    ServerSubmitted event,
    Emitter<ServersState> emit,
  ) async {
    if (state.isSaving) return;
    emit(state.copyWith(isSaving: true, error: const Value(null)));
    try {
      final id = event.id;
      if (id case final idToEdit?) {
        final index = state.servers.indexWhere((server) => server.id == idToEdit);
        if (index >= 0) {
          final updated =
              state.servers[index].copyWith(name: event.name, url: event.url);
          await updateServer(updated);
          emit(
            state.copyWith(
              servers: [
                for (var i = 0; i < state.servers.length; i++)
                  i == index ? updated : state.servers[i],
              ],
            ),
          );
          // A new URL may mean a new server: re-test so the status line is
          // not stale.
          await _runTest(idToEdit, event.url, emit);
        }
      } else {
        final created =
            await addServer(name: event.name, url: event.url);
        emit(
          state.copyWith(
            servers: [...state.servers, created],
            statuses: _withStatus(created.id, ConnectionStatus.checking),
          ),
        );
        await _runTest(created.id, created.url, emit);
      }
    } catch (error) {
      emit(
        state.copyWith(
          isSaving: false,
          error: Value(_describe(error)),
        ),
      );
      return;
    }
    emit(state.copyWith(isSaving: false));
  }

  Future<void> _onDeleteConfirmed(
    ServerDeleteConfirmed event,
    Emitter<ServersState> emit,
  ) async {
    if (state.deletingId != null) return;
    emit(state.copyWith(deletingId: Value(event.id), error: const Value(null)));
    try {
      await deleteServer(event.id);
      // Deleting the active profile may activate another one, and deleting
      // the last re-seeds the default (S6): reload both from the
      // repository so state agrees with what was persisted.
      final servers = await listServers();
      final active = await getActiveServer();
      final statuses = {
        for (final entry in state.statuses.entries)
          if (entry.key != event.id) entry.key: entry.value,
      };
      emit(
        state.copyWith(
          deletingId: const Value(null),
          servers: servers,
          activeId: Value(active.id),
          statuses: statuses,
        ),
      );
      // A re-seeded (or otherwise fresh) profile has no status yet: test
      // it the same way the load path does, so no row is left stuck on
      // the checking fallback.
      await _testAllMissing(servers, emit);
    } catch (error) {
      emit(
        state.copyWith(
          deletingId: const Value(null),
          error: Value(_describe(error)),
        ),
      );
    }
  }

  Future<void> _onActivateRequested(
    ServerActivateRequested event,
    Emitter<ServersState> emit,
  ) async {
    if (event.id == state.activeId) return;
    if (!state.servers.any((server) => server.id == event.id)) return;
    try {
      await setActiveServer(event.id);
      emit(
        state.copyWith(activeId: Value(event.id), error: const Value(null)),
      );
    } catch (error) {
      emit(state.copyWith(error: Value(_describe(error))));
    }
  }

  /// Failure copy for profile operations. Connection-test failures never
  /// reach the bloc: the repository maps them into [ConnectionTest] and the
  /// UI shows that message as-is (S9).
  static String _describe(Object error) {
    final message = error.toString().trim();
    return message.isEmpty ? 'Something went wrong. Try again.' : message;
  }
}
