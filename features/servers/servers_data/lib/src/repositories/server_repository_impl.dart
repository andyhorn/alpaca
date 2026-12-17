import 'dart:async';
import 'dart:convert';

import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:utils/utils.dart';
import 'package:uuid/uuid.dart';

/// The [SharedPreferences] key for the saved server profiles (JSON array).
///
/// The string keeps its old name: renaming it would orphan saved servers.
const String serverListKey = 'ollama_servers';

/// The [SharedPreferences] key for the active profile's id.
const String activeServerIdKey = 'ollama_active_server_id';

/// A factory for the transient [LmStudioClient] used by
/// [ServerRepositoryImpl.testConnection].
typedef LmStudioClientFactory = LmStudioClient Function(Uri baseUrl);

/// A [ServerRepository] persisted in [SharedPreferences].
///
/// Profiles live under [serverListKey] as a JSON array and the active
/// profile's id under [activeServerIdKey]. The list may be empty: nothing is
/// seeded, and deleting the last profile leaves no active id (S6).
class ServerRepositoryImpl implements ServerRepository {
  ServerRepositoryImpl(
    this._prefs, {
    LmStudioClientFactory? lmStudioClientFactory,
    String Function()? idGenerator,
  }) : _lmStudioClientFactory =
           lmStudioClientFactory ?? _defaultLmStudioClientFactory,
       _idGenerator = idGenerator ?? const Uuid().v4;

  /// How long a connection test waits for the server to answer.
  static const Duration connectionTestTimeout = Duration(seconds: 5);

  /// The default transient client: short timeout so an unreachable host
  /// fails fast (S4).
  static LmStudioClient _defaultLmStudioClientFactory(Uri baseUrl) {
    return LmStudioClient(baseUrl, requestTimeout: connectionTestTimeout);
  }

  final SharedPreferences _prefs;
  final LmStudioClientFactory _lmStudioClientFactory;
  final String Function() _idGenerator;

  @override
  Future<List<ServerProfile>> listServers() async {
    return _load();
  }

  @override
  Future<ServerProfile> addServer({
    required String name,
    required String url,
  }) async {
    final profiles = _load();
    final profile = ServerProfile(
      id: _idGenerator(),
      name: name,
      url: url,
      addedAt: DateTime.now(),
    );
    _persist([...profiles, profile]);
    final activeId = _prefs.getString(activeServerIdKey);
    if (!profiles.any((existing) => existing.id == activeId)) {
      _prefs.setString(activeServerIdKey, profile.id);
    }
    return profile;
  }

  @override
  Future<void> updateServer(ServerProfile profile) async {
    final profiles = _load();
    final updated = [
      for (final existing in profiles)
        if (existing.id == profile.id) profile else existing,
    ];
    _persist(updated);
  }

  @override
  Future<void> deleteServer(String id) async {
    final profiles = _load();
    final remaining = [
      for (final profile in profiles)
        if (profile.id != id) profile,
    ];

    final wasActive = _prefs.getString(activeServerIdKey) == id;
    _persist(remaining);
    if (remaining.isEmpty) {
      _prefs.remove(activeServerIdKey);
      return;
    }
    if (wasActive) {
      // Deleting the active profile activates the first remaining one (S6).
      _prefs.setString(activeServerIdKey, remaining.first.id);
    }
  }

  @override
  Future<ServerProfile?> getActiveServer() async {
    final profiles = _load();
    if (profiles.isEmpty) {
      _prefs.remove(activeServerIdKey);
      return null;
    }
    final activeId = _prefs.getString(activeServerIdKey);
    for (final profile in profiles) {
      if (profile.id == activeId) return profile;
    }
    // The active id is missing or points nowhere: fall back to the first
    // profile and repair the stored id.
    final fallback = profiles.first;
    _prefs.setString(activeServerIdKey, fallback.id);
    return fallback;
  }

  @override
  Future<void> setActiveServer(String id) async {
    final profiles = _load();
    if (profiles.any((profile) => profile.id == id)) {
      _prefs.setString(activeServerIdKey, id);
    }
  }

  @override
  Future<ConnectionTest> testConnection({required String url}) async {
    final baseUrl = Uri.parse(url);
    final stopwatch = Stopwatch()..start();
    final client = _lmStudioClientFactory(baseUrl);
    try {
      await client.listModels();
      stopwatch.stop();
      return ConnectionTest.success(latency: stopwatch.elapsed);
    } on BackendException catch (error) {
      // The clients already phrase transport, timeout, and API failures in
      // user-readable terms (S9).
      return ConnectionTest.failure(error.message);
    } finally {
      client.close();
    }
  }

  List<ServerProfile> _load() {
    final raw = _prefs.getString(serverListKey);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in decoded)
          ?_profileFromStored(item as Map<String, dynamic>),
      ];
    } catch (_) {
      // Corrupt or wrong-shaped store (not JSON, not a list, malformed
      // elements): treat it as empty, so the next write replaces it instead
      // of a cast/parse error escaping to the app's startup.
      return const [];
    }
  }

  /// Drops a profile saved as an Ollama server. A profile with no
  /// `backendType` was written after the key was removed, so it is kept.
  ServerProfile? _profileFromStored(Map<String, dynamic> json) {
    if (json['backendType'] == 'ollama') return null;
    return ServerProfile.fromJson(json);
  }

  void _persist(List<ServerProfile> profiles) {
    _prefs.setString(
      serverListKey,
      jsonEncode([for (final profile in profiles) profile.toJson()]),
    );
  }
}
