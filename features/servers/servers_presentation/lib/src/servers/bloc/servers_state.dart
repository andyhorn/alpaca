import 'package:patch/patch.dart';
import 'package:servers_domain/servers_domain.dart';

/// The connection status of one profile for the current screen session
/// (S8: in-memory only, re-tested on load and on demand).
class ConnectionStatus {
  const ConnectionStatus._(this.test);

  /// A test is in flight (or has not run yet).
  static const ConnectionStatus checking = ConnectionStatus._(null);

  /// The last test finished with [test].
  static ConnectionStatus of(ConnectionTest test) => ConnectionStatus._(test);

  /// The last test result; null while [isChecking].
  final ConnectionTest? test;

  /// True while a test is in flight.
  bool get isChecking => test == null;
}

/// Immutable state rendered by `ServersView`.
class ServersState {
  /// Starts in the loading state: the screen dispatches
  /// `ServersLoadRequested` as soon as the bloc is created, so the first
  /// frame shows a spinner instead of an empty list.
  const ServersState({
    this.isLoading = true,
    this.error,
    this.servers = const [],
    this.activeId,
    this.statuses = const {},
    this.testingId,
    this.deletingId,
    this.isSaving = false,
  });

  /// Whether the initial (or refresh) load is in flight.
  final bool isLoading;

  /// The user-facing error message, when the last operation failed.
  final String? error;

  /// The saved profiles, in stored order.
  final List<ServerProfile> servers;

  /// The id of the active profile; null until the first load completes.
  final String? activeId;

  /// Per-profile connection statuses (S8).
  final Map<String, ConnectionStatus> statuses;

  /// The profile whose on-demand retest is in flight, if any.
  final String? testingId;

  /// The profile whose confirmed delete is in flight, if any.
  final String? deletingId;

  /// Whether an add or edit submission is in flight.
  final bool isSaving;

  bool isActive(String id) => activeId == id;

  ServersState copyWith({
    bool? isLoading,
    Patch<String?> error = const Unchanged(),
    List<ServerProfile>? servers,
    Patch<String?> activeId = const Unchanged(),
    Map<String, ConnectionStatus>? statuses,
    Patch<String?> testingId = const Unchanged(),
    Patch<String?> deletingId = const Unchanged(),
    bool? isSaving,
  }) {
    return ServersState(
      isLoading: isLoading ?? this.isLoading,
      error: error.resolve(this.error),
      servers: servers ?? this.servers,
      activeId: activeId.resolve(this.activeId),
      statuses: statuses ?? this.statuses,
      testingId: testingId.resolve(this.testingId),
      deletingId: deletingId.resolve(this.deletingId),
      isSaving: isSaving ?? this.isSaving,
    );
  }
}
