import 'dart:async';

import 'package:servers_domain/servers_domain.dart';

/// A configurable in-memory [ServerRepository] for bloc and widget tests.
class FakeServerRepository implements ServerRepository {
  final List<ServerProfile> _servers = <ServerProfile>[];
  String? _activeId;
  Object? listError;
  Object? modelNamesError;

  FakeServerRepository() {
    // Add a default server
    _servers.add(
      ServerProfile(
        id: 'local',
        name: 'Local',
        url: 'http://localhost:1234',
        addedAt: DateTime.utc(2026, 11, 5),
        backendType: .lmStudio,
      ),
    );
    _activeId = 'local';
  }

  /// Returns the list of servers.
  List<ServerProfile> get servers => List.unmodifiable(_servers);

  /// Returns the mutable list of servers for tests that need to modify it.
  List<ServerProfile> get serversList => _servers;

  @override
  Future<List<ServerProfile>> listServers() async {
    if (listError case final error?) {
      throw error;
    }
    return servers;
  }

  @override
  Future<ServerProfile> addServer({
    required String name,
    required String url,
    BackendType backendType = .lmStudio,
  }) async {
    final profile = ServerProfile(
      id: 'id-${_servers.length + 1}',
      name: name,
      url: url,
      addedAt: DateTime.now(),
      backendType: backendType,
    );
    _servers.add(profile);
    if (_activeId == null) {
      _activeId = profile.id;
    }
    return profile;
  }

  @override
  Future<void> updateServer(ServerProfile profile) async {
    _servers.removeWhere((s) => s.id == profile.id);
    _servers.add(profile);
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
    if (_activeId case final id?) {
      return _servers.firstWhere((s) => s.id == id);
    }
    return _servers.isNotEmpty ? _servers.first : ServerProfile(
      id: 'localhost',
      name: 'localhost',
      url: 'http://localhost:1234',
      addedAt: DateTime.now(),
      backendType: .lmStudio,
    );
  }

  @override
  Future<void> setActiveServer(String id) async {
    if (_servers.any((s) => s.id == id)) {
      _activeId = id;
    }
  }

  @override
  Future<List<String>> listModelNames(String serverId) async {
    if (modelNamesError case final error?) {
      throw error;
    }
    return ['llama3', 'mistral'];
  }

  @override
  Future<ConnectionTest> testConnection({
    required String url,
    required BackendType backendType,
  }) async {
    return ConnectionTest.success(latency: const Duration(milliseconds: 10));
  }

  @override
  Future<ConnectionTest> testServerReachability(String host) async {
    return ConnectionTest.success(latency: const Duration(milliseconds: 10));
  }

  @override
  Stream<DiscoveredServer> discoverServers() => const Stream.empty();
}
