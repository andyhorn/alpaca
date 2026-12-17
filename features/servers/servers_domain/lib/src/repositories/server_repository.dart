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

  /// Deletes the profile with [id] and its saved token. See the class docs
  /// for the delete-active/delete-last rules.
  Future<void> deleteServer(String id);

  /// The currently active profile, or null when no profile is saved.
  Future<domain.ServerProfile?> getActiveServer();

  /// Activates the profile with [id].
  Future<void> setActiveServer(String id);

  /// Pings the LM Studio server at [url] and reports the outcome.
  ///
  /// LM Studio has no version endpoint, so its model list is requested and
  /// only latency is reported. [token] is sent as the API token when it is
  /// not null or empty; a profile that is not saved yet has no stored token
  /// to look up.
  Future<domain.ConnectionTest> testConnection({
    required String url,
    String? token,
  });

  /// The API token saved for the profile [id], or null when there is none or
  /// it cannot be read.
  Future<String?> readToken(String id);

  /// Saves [token] for the profile [id]. An empty [token] removes it. The
  /// token is kept apart from the profile, in secure storage.
  Future<void> saveToken(String id, String token);
}
