import 'package:servers_domain/servers_domain.dart';

/// Builds a [ServerProfile] for tests.
ServerProfile testServer(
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

/// A configurable in-memory [ServerRepository] for bloc and widget tests.
class FakeServerRepository implements ServerRepository {
  FakeServerRepository({
    List<ServerProfile>? servers,
    ConnectionTest? fallbackResult,
  })  : servers = servers ??
            [
              testServer('local', name: 'Local', url: 'http://localhost:11434'),
              testServer(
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

  final List<String> testedUrls = [];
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
  }) async {
    if (addError case final error?) throw error;
    final profile = ServerProfile(
      id: 'new-${servers.length + 1}',
      name: name,
      url: url,
      addedAt: DateTime.utc(2026, 11, 6),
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
    if (servers.isNotEmpty && activeId == id) {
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

  @override
  Future<ConnectionTest> testConnection(String url) async {
    testedUrls.add(url);
    if (testResultsByURL[url] case final result?) return result;
    return defaultTestResult;
  }
}
