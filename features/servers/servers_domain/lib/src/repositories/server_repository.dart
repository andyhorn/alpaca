import 'package:servers_domain/servers_domain.dart' as domain;

/// Persists server profiles and records which one is active.
///
/// At least one profile always exists: deleting the active profile activates
/// the first remaining one, and deleting the last re-seeds the localhost
/// default.
abstract interface class ServerRepository {
  /// Lists the saved profiles, in the order they were added.
  Future<List<domain.ServerProfile>> listServers();

  /// Adds a profile of kind [backendType] and persists it; returns the
  /// stored profile (with its minted id and timestamp).
  Future<domain.ServerProfile> addServer({
    required String name,
    required String url,
    domain.BackendType backendType = domain.BackendType.ollama,
  });

  /// Replaces the stored profile that has the same [domain.ServerProfile.id].
  Future<void> updateServer(domain.ServerProfile profile);

  /// Deletes the profile with [id]. See the class docs for the
  /// delete-active/delete-last rules.
  Future<void> deleteServer(String id);

  /// The currently active profile. Never null (see class docs).
  Future<domain.ServerProfile> getActiveServer();

  /// Activates the profile with [id].
  Future<void> setActiveServer(String id);

  /// Lists the names of the models installed on the server with [serverId].
  ///
  /// Throws if the profile is unknown or the server cannot be reached.
  Future<List<String>> listModelNames(String serverId);

  /// Pings the [backendType] server at [url] and reports the outcome.
  ///
  /// Ollama is asked for its version. LM Studio has no version endpoint, so
  /// its model list is requested and only latency is reported. A pass never
  /// claims an API token is valid.
  Future<domain.ConnectionTest> testConnection({
    required String url,
    required domain.BackendType backendType,
  });

  /// Discovers Ollama servers on the local network
  /// Emits discovered servers as they are found and verified
  Stream<domain.DiscoveredServer> discoverServers();

  /// Tests if a host responds to Ollama's version endpoint
  Future<domain.ConnectionTest> testServerReachability(String host);
}
