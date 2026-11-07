import 'dart:async';

import 'package:servers_domain/servers_domain.dart';

/// Fake implementation of ServerRepository for testing
class FakeServerRepository implements ServerRepository {
  final List<ServerProfile> _servers = [];
  String? _activeId;

  final StreamController<DiscoveredServer> _discoveryController =
      StreamController<DiscoveredServer>();
  final List<DiscoveredServer> _discoveredServers = [];

  FakeServerRepository() {
    // Add a default server
    _servers.add(
      ServerProfile(
        id: 'id-1',
        name: 'Local',
        url: 'http://localhost:11434',
        addedAt: DateTime.utc(2026, 11, 5),
      ),
    );
    _activeId = 'id-1';
  }

  @override
  Future<List<ServerProfile>> listServers() async {
    return List.unmodifiable(_servers);
  }

  @override
  Future<ServerProfile> addServer({
    required String name,
    required String url,
    BackendType backendType = .ollama,
  }) async {
    final id = 'id-${_servers.length + 1}';
    final server = ServerProfile(
      id: id,
      name: name,
      url: url,
      addedAt: DateTime.now(),
      backendType: backendType,
    );
    _servers.add(server);
    return server;
  }

  @override
  Future<void> updateServer(ServerProfile profile) async {
    final index = _servers.indexWhere((s) => s.id == profile.id);
    if (index >= 0) {
      _servers[index] = profile;
    }
  }

  @override
  Future<void> deleteServer(String id) async {
    _servers.removeWhere((s) => s.id == id);
    if (_activeId == id) {
      _activeId = _servers.isNotEmpty ? _servers.first.id : null;
    }
  }

  @override
  Future<ServerProfile> getActiveServer() async {
    if (_activeId == null || _servers.isEmpty) {
      // Return the first server as fallback
      return _servers.first;
    }
    return _servers.firstWhere((s) => s.id == _activeId);
  }

  @override
  Future<void> setActiveServer(String id) async {
    if (_servers.any((s) => s.id == id)) {
      _activeId = id;
    }
  }

  @override
  Future<List<String>> listModelNames(String serverId) async => const [];

  @override
  Future<ConnectionTest> testConnection({
    required String url,
    required BackendType backendType,
  }) async {
    // Simulate a successful connection
    return ConnectionTest.success(
      version: '0.40.11',
      latency: const Duration(milliseconds: 100),
    );
  }

  @override
  Stream<DiscoveredServer> discoverServers() {
    // Add some fake discovered servers
    _discoveredServers.clear();
    _discoveredServers.addAll([
      DiscoveredServer(
        host: 'ollama.local',
        ip: '192.168.1.100',
        discoveredAt: DateTime.now(),
        isOllama: true,
        version: '0.40.11',
        latency: const Duration(milliseconds: 150),
      ),
      DiscoveredServer(
        host: 'ollama2.local',
        ip: '192.168.1.101',
        discoveredAt: DateTime.now(),
        isOllama: true,
        version: '0.40.10',
        latency: const Duration(milliseconds: 200),
      ),
      DiscoveredServer(
        host: 'unknown-device',
        ip: '192.168.1.102',
        discoveredAt: DateTime.now(),
        isOllama: false,
        error: 'Not an Ollama server',
      ),
    ]);

    // Stream the discovered servers
    return Stream.fromIterable(_discoveredServers);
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

  void dispose() {
    _discoveryController.close();
  }
}
