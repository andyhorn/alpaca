import 'package:servers_domain/servers_domain.dart' as domain;

/// Persists server profiles and records which one is active.
///
/// The list may be empty. Deleting the active profile activates the first
/// remaining one; deleting the last leaves no active profile, and adding a
/// profile when none is active activates it.
abstract interface class ServerRepository {
  /// Lists the saved profiles, in the order they were added.
  Future<List<domain.ServerProfile>> listServers();

  /// Adds a profile and persists it; returns the stored profile (with its
  /// minted id and timestamp).
  Future<domain.ServerProfile> addServer({
    required String name,
    required String url,
  });

  /// Replaces the stored profile that has the same [domain.ServerProfile.id].
  Future<void> updateServer(domain.ServerProfile profile);

  /// Deletes the profile with [id]. See the class docs for the
  /// delete-active/delete-last rules.
  Future<void> deleteServer(String id);

  /// The currently active profile, or null when no profile is saved.
  Future<domain.ServerProfile?> getActiveServer();

  /// Activates the profile with [id].
  Future<void> setActiveServer(String id);

  /// Pings the LM Studio server at [url] and reports the outcome.
  ///
  /// LM Studio has no version endpoint, so its model list is requested and
  /// only latency is reported. A pass never claims an API token is valid.
  Future<domain.ConnectionTest> testConnection({required String url});
}
