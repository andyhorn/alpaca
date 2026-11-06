import 'package:servers_domain/servers_domain.dart' as domain;

/// Persists Ollama server profiles and records which one is active.
///
/// At least one profile always exists: deleting the active profile activates
/// the first remaining one, and deleting the last re-seeds the localhost
/// default.
abstract interface class ServerRepository {
  /// Lists the saved profiles, in the order they were added.
  Future<List<domain.ServerProfile>> listServers();

  /// Adds a profile and persists it; returns the stored profile (with its
  /// minted id and timestamp).
  Future<domain.ServerProfile> addServer({
    required String name,
    required String url,
  });

  /// Replaces the profile's [domain.ServerProfile.name] and
  /// [domain.ServerProfile.url]; the id and added timestamp are preserved.
  Future<void> updateServer(domain.ServerProfile profile);

  /// Deletes the profile with [id]. See the class docs for the
  /// delete-active/delete-last rules.
  Future<void> deleteServer(String id);

  /// The currently active profile. Never null (see class docs).
  Future<domain.ServerProfile> getActiveServer();

  /// Activates the profile with [id].
  Future<void> setActiveServer(String id);

  /// Pings the Ollama server at [url] (`GET /api/version`) and reports the
  /// outcome.
  Future<domain.ConnectionTest> testConnection(String url);

  /// Discovers Ollama servers on the local network
  /// Emits discovered servers as they are found and verified
  Stream<domain.DiscoveredServer> discoverServers();

  /// Tests if a host responds to Ollama's version endpoint
  Future<domain.ConnectionTest> testServerReachability(String host);
}
