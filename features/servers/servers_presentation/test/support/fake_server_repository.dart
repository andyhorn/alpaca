import 'dart:async';

import 'package:servers_domain/servers_domain.dart';

/// Builds a [ServerProfile] for tests.
ServerProfile _testServer(
  String id, {
  String? name,
  String? url,
}) {
  return ServerProfile(
    id: id,
    name: name ?? id,
    url: url ?? 'http://$id:11434',
    addedAt: DateTime.utc(2026, 11, 5),
  );
}

/// The default `lan` profile, but pointing at an LM Studio server.
ServerProfile testLmStudioLanServer() {
  return ServerProfile(
    id: 'lan',
    name: 'LAN box',
    url: 'http://192.168.1.10:11434',
    addedAt: DateTime.utc(2026, 11, 5),
    backendType: .lmStudio,
  );
}

/// A configurable in-memory [ServerRepository] for bloc and widget tests.
///
/// Mirrors the S6 invariant: when the last profile is deleted, a fresh
/// localhost profile is re-seeded and becomes active.
class FakeServerRepository implements ServerRepository {
  FakeServerRepository({
    List<ServerProfile>? servers,
    ConnectionTest? fallbackResult,
  })  : servers = servers ??
            [
              _testServer('local', name: 'Local', url: 'http://localhost:11434'),
              _testServer(
                'lan',
                name: 'LAN box',
                url: 'http://192.168.1.10:11434',
              ),
            ],
        defaultTestResult = fallbackResult ??
            ConnectionTest.success(
              version: '0.40.11',
              latency: const Duration(milliseconds: 12),
            );

  List<ServerProfile> servers;

  String activeId = 'local';

  /// The result [testConnection] returns for URLs absent from
  /// [testResultsByURL].
  final ConnectionTest defaultTestResult;

  /// Per-URL results for [testConnection].
  final Map<String, ConnectionTest> testResultsByURL = {};

  /// When set, the corresponding operation throws this error.
  Object? listError;
  Object? addError;
  Object? deleteError;
  Object? activateError;

  /// When set, [testConnection] throws this error.
  Object? testError;

  /// When set, [testConnection] awaits this completer instead of
  /// returning, so tests can observe the UI mid-test.
  Completer<ConnectionTest>? heldTest;

  final List<String> testedUrls = [];
  final List<BackendType> testedBackendTypes = [];
  final List<String> activatedIds = [];
  final List<String> deletedIds = [];

  @override
  Future<List<ServerProfile>> listServers() async {
    if (listError case final error?) throw error;
    return List.of(servers);
  }

  @override
  Future<ServerProfile> addServer({
    required String name,
    required String url,
    BackendType backendType = .ollama,
  }) async {
    if (addError case final error?) throw error;
    final profile = ServerProfile(
      id: 'new-${servers.length + 1}',
      name: name,
      url: url,
      addedAt: DateTime.utc(2026, 11, 6),
      backendType: backendType,
    );
    servers.add(profile);
    return profile;
  }

  @override
  Future<void> updateServer(ServerProfile profile) async {
    final index = servers.indexWhere((server) => server.id == profile.id);
    if (index >= 0) servers[index] = profile;
  }

  @override
  Future<void> deleteServer(String id) async {
    if (deleteError case final error?) throw error;
    deletedIds.add(id);
    servers.removeWhere((server) => server.id == id);
    if (servers.isEmpty) {
      // S6: deleting the last profile re-seeds the localhost default.
      servers.add(
        _testServer(
          'reseeded',
          name: 'localhost',
          url: 'http://localhost:11434',
        ),
      );
      activeId = 'reseeded';
      return;
    }
    if (activeId == id) {
      activeId = servers.first.id;
    }
  }

  @override
  Future<ServerProfile> getActiveServer() async {
    for (final server in servers) {
      if (server.id == activeId) return server;
    }
    return servers.first;
  }

  @override
  Future<void> setActiveServer(String id) async {
    if (activateError case final error?) throw error;
    activatedIds.add(id);
    if (servers.any((server) => server.id == id)) {
      activeId = id;
    }
  }

  /// The names [listModelNames] returns.
  List<String> modelNames = const [];

  /// When set, [listModelNames] throws this error.
  Object? modelNamesError;

  @override
  Future<List<String>> listModelNames(String serverId) async {
    if (modelNamesError case final error?) throw error;
    return modelNames;
  }

  @override
  Future<ConnectionTest> testConnection({
    required String url,
    required BackendType backendType,
  }) async {
    if (testError case final error?) throw error;
    testedUrls.add(url);
    testedBackendTypes.add(backendType);
    if (heldTest case final held?) return held.future;
    if (testResultsByURL[url] case final result?) return result;
    return defaultTestResult;
  }

  @override
  Stream<DiscoveredServer> discoverServers() async* {
    // For tests, yield immediately to avoid timing issues
    await Future<void>.delayed(const Duration(milliseconds: 10));
    yield DiscoveredServer(
      host: 'test.local',
      ip: '192.168.1.100',
      discoveredAt: DateTime.now(),
      isOllama: true,
      version: '0.40.11',
      latency: const Duration(milliseconds: 50),
    );
  }

  @override
  Future<ConnectionTest> testServerReachability(String host) async {
    // Simulate testing a host
    final isOllama = host.contains('ollama');
    if (isOllama) {
      return ConnectionTest.success(
        version: '0.40.11',
        latency: const Duration(milliseconds: 100),
      );
    } else {
      return ConnectionTest.failure('Not an Ollama server');
    }
  }
}