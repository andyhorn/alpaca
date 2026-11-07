import 'dart:async';
import 'dart:convert';

import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:ollama_client/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:utils/utils.dart';
import 'package:uuid/uuid.dart';
import 'package:servers_data/servers_data.dart';

/// The [SharedPreferences] key for the saved server profiles (JSON array).
const String serverListKey = 'ollama_servers';

/// The [SharedPreferences] key for the active profile's id.
const String activeServerIdKey = 'ollama_active_server_id';

/// The [SharedPreferences] key holding the pre-profiles server URL.
///
/// Read-only after the profiles migration: seeding copies it once and never
/// writes it back, so it stays as evidence of the legacy value.
const String legacyServerUrlKey = 'ollama_server_url';

/// The default Ollama server URL, used when no legacy value is available.
final String defaultServerUrl = BackendType.ollama.defaultUrl;

/// A factory for the transient [OllamaClient] used by
/// [ServerRepositoryImpl.testConnection] and [ServerRepositoryImpl.listModelNames].
typedef OllamaClientFactory = OllamaClient Function(Uri baseUrl);

/// A factory for the transient [LmStudioClient] used by
/// [ServerRepositoryImpl.testConnection] and [ServerRepositoryImpl.listModelNames].
///
/// [unreachableHint] is the repository's hint, for the client to append to
/// its network errors.
typedef LmStudioClientFactory = LmStudioClient Function(
  Uri baseUrl, {
  String? unreachableHint,
});

/// A [ServerRepository] persisted in [SharedPreferences].
///
/// Profiles live under [serverListKey] as a JSON array and the active
/// profile's id under [activeServerIdKey]. At least one profile always
/// exists: an empty store is seeded once from the legacy
/// [legacyServerUrlKey] (falling back to [defaultServerUrl]), and deleting
/// the last profile re-seeds the default (S2, S6).
class ServerRepositoryImpl implements ServerRepository {
  ServerRepositoryImpl(
    this._prefs, {
    OllamaClientFactory? clientFactory,
    LmStudioClientFactory? lmStudioClientFactory,
    this.unreachableHint,
    String Function()? idGenerator,
    NetworkDiscoveryService? discoveryService,
  }) : _clientFactory = clientFactory ?? _defaultClientFactory,
       _lmStudioClientFactory =
           lmStudioClientFactory ?? _defaultLmStudioClientFactory,
       _idGenerator = idGenerator ?? const Uuid().v4,
       _discoveryService = discoveryService ?? NetworkDiscoveryService();

  /// How long a connection test waits for the server to answer.
  static const Duration connectionTestTimeout = Duration(seconds: 5);

  /// The default transient client: short timeout so an unreachable host
  /// fails fast (S4).
  static OllamaClient _defaultClientFactory(Uri baseUrl) {
    return OllamaClient(baseUrl, requestTimeout: connectionTestTimeout);
  }

  /// The default transient LM Studio client, with the same short timeout.
  static LmStudioClient _defaultLmStudioClientFactory(
    Uri baseUrl, {
    String? unreachableHint,
  }) {
    return LmStudioClient(
      baseUrl,
      unreachableHint: unreachableHint,
      requestTimeout: connectionTestTimeout,
    );
  }

  /// Advice appended to LM Studio network errors, such as turning on CORS on
  /// web. Null when there is none.
  final String? unreachableHint;

  final SharedPreferences _prefs;
  final OllamaClientFactory _clientFactory;
  final LmStudioClientFactory _lmStudioClientFactory;
  final String Function() _idGenerator;
  final NetworkDiscoveryService _discoveryService;

  @override
  Future<List<ServerProfile>> listServers() async {
    return _profiles();
  }

  @override
  Future<ServerProfile> addServer({
    required String name,
    required String url,
    BackendType backendType = .ollama,
  }) async {
    final profiles = await _profiles();
    final profile = ServerProfile(
      id: _idGenerator(),
      name: name,
      url: url,
      addedAt: DateTime.now(),
      backendType: backendType,
    );
    _persist([...profiles, profile]);
    return profile;
  }

  @override
  Future<void> updateServer(ServerProfile profile) async {
    final profiles = await _profiles();
    final updated = [
      for (final existing in profiles)
        if (existing.id == profile.id) profile else existing,
    ];
    _persist(updated);
  }

  @override
  Future<void> deleteServer(String id) async {
    final profiles = await _profiles();
    final remaining = [
      for (final profile in profiles)
        if (profile.id != id) profile,
    ];

    if (remaining.isEmpty) {
      // Deleting the last profile re-seeds the localhost default only —
      // never the legacy key, which belongs to first-run migration (S6).
      _reseedDefault();
      return;
    }

    final wasActive = _prefs.getString(activeServerIdKey) == id;
    _persist(remaining);
    if (wasActive) {
      // Deleting the active profile activates the first remaining one (S6).
      _prefs.setString(activeServerIdKey, remaining.first.id);
    }
  }

  @override
  Future<ServerProfile> getActiveServer() async {
    final profiles = await _profiles();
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
    final profiles = await _profiles();
    if (profiles.any((profile) => profile.id == id)) {
      _prefs.setString(activeServerIdKey, id);
    }
  }

  LmStudioClient _lmStudioClient(Uri baseUrl) {
    return _lmStudioClientFactory(baseUrl, unreachableHint: unreachableHint);
  }

  @override
  Future<List<String>> listModelNames(String serverId) async {
    final profile = (await listServers()).firstWhere(
      (server) => server.id == serverId,
    );
    final baseUrl = Uri.parse(profile.url);
    switch (profile.backendType) {
      case .ollama:
        final models = await _clientFactory(baseUrl).listModels();
        return [for (final model in models) model.name];
      case .lmStudio:
        final client = _lmStudioClient(baseUrl);
        try {
          final models = await client.listModels();
          return [for (final model in models) model.key];
        } finally {
          client.close();
        }
    }
  }

  @override
  Future<ConnectionTest> testConnection({
    required String url,
    required BackendType backendType,
  }) async {
    final baseUrl = Uri.parse(url);
    final stopwatch = Stopwatch()..start();
    try {
      switch (backendType) {
        case .ollama:
          final version = await _clientFactory(baseUrl).getVersion();
          stopwatch.stop();
          return ConnectionTest.success(
            version: version.version,
            latency: stopwatch.elapsed,
          );
        case .lmStudio:
          final client = _lmStudioClient(baseUrl);
          try {
            await client.listModels();
          } finally {
            client.close();
          }
          stopwatch.stop();
          return ConnectionTest.success(latency: stopwatch.elapsed);
      }
    } on BackendException catch (error) {
      // The clients already phrase transport, timeout, and API failures in
      // user-readable terms (S9).
      return ConnectionTest.failure(error.message);
    }
  }

  @override
  Stream<DiscoveredServer> discoverServers() async* {
    try {
      final subnet = await _discoveryService.getCurrentSubnet();
      await for (final discovered in _discoveryService.scanNetwork(subnet)) {
        yield discovered;
      }
    } catch (error) {
      yield DiscoveredServer(
        host: 'error',
        discoveredAt: DateTime.now(),
        error: error.toString(),
      );
    }
  }

  @override
  Future<ConnectionTest> testServerReachability(String host) async {
    final stopwatch = Stopwatch()..start();
    try {
      final client = _clientFactory(Uri.parse('http://$host:11434'));
      final version = await client.getVersion();
      stopwatch.stop();
      return ConnectionTest.success(
        version: version.version,
        latency: stopwatch.elapsed,
      );
    } on OllamaException catch (error) {
      return ConnectionTest.failure(error.message);
    }
  }

  /// Returns the stored profiles, seeding the store when it is empty.
  Future<List<ServerProfile>> _profiles() async {
    final profiles = _load();
    if (profiles.isEmpty) {
      return [_seed()];
    }
    return profiles;
  }

  /// Seeds a single profile from the legacy URL pref (S2) and persists it
  /// as the active one.
  ServerProfile _seed() {
    final url =
        isValidServerUrl(_prefs.getString(legacyServerUrlKey)?.trim() ?? '')
        ? _prefs.getString(legacyServerUrlKey)!.trim()
        : defaultServerUrl;
    return _persistAsActive(
      ServerProfile(
        id: _idGenerator(),
        name: Uri.parse(url).host,
        url: url,
        addedAt: DateTime.now(),
      ),
    );
  }

  /// Re-seeds the store with the localhost default after the last profile
  /// was deleted (S6).
  void _reseedDefault() {
    _persistAsActive(
      ServerProfile(
        id: _idGenerator(),
        name: Uri.parse(defaultServerUrl).host,
        url: defaultServerUrl,
        addedAt: DateTime.now(),
      ),
    );
  }

  ServerProfile _persistAsActive(ServerProfile profile) {
    _persist([profile]);
    _prefs.setString(activeServerIdKey, profile.id);
    return profile;
  }

  List<ServerProfile> _load() {
    final raw = _prefs.getString(serverListKey);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in decoded)
          ServerProfile.fromJson(item as Map<String, dynamic>),
      ];
    } catch (_) {
      // Corrupt or wrong-shaped store (not JSON, not a list, malformed
      // elements): treat it as empty so the seed path heals it instead of
      // letting a cast/parse error escape to the app's startup.
      return const [];
    }
  }

  void _persist(List<ServerProfile> profiles) {
    _prefs.setString(
      serverListKey,
      jsonEncode([for (final profile in profiles) profile.toJson()]),
    );
  }
}
