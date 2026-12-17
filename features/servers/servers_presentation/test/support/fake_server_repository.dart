import 'dart:async';

import 'package:servers_domain/servers_domain.dart';

/// Builds a [ServerProfile] for tests.
ServerProfile _testServer(String id, {String? name, String? url}) {
  return ServerProfile(
    id: id,
    name: name ?? id,
    url: url ?? 'http://$id:11434',
    addedAt: DateTime.utc(2026, 11, 5),
  );
}

/// A configurable in-memory [ServerRepository] for bloc and widget tests.
///
/// Mirrors the repository: the list may be empty, the first added profile
/// becomes active, and deleting the last one leaves no active profile.
class FakeServerRepository implements ServerRepository {
  FakeServerRepository({
    List<ServerProfile>? servers,
    ConnectionTest? fallbackResult,
  }) : servers =
           servers ??
           [
             _testServer('local', name: 'Local', url: 'http://localhost:11434'),
             _testServer(
               'lan',
               name: 'LAN box',
               url: 'http://192.168.1.10:11434',
             ),
           ],
       activeId = servers != null && servers.isEmpty ? null : 'local',
       defaultTestResult =
           fallbackResult ??
           ConnectionTest.success(latency: const Duration(milliseconds: 12));

  List<ServerProfile> servers;

  String? activeId;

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
  Object? saveTokenError;

  /// When set, [testConnection] throws this error.
  Object? testError;

  /// When set, [testConnection] awaits this completer instead of
  /// returning, so tests can observe the UI mid-test.
  Completer<ConnectionTest>? heldTest;

  final List<String> testedUrls = [];

  /// The token passed with each [testConnection] call, in order.
  final List<String?> testedTokens = [];

  /// Saved tokens by profile id.
  final Map<String, String> tokens = {};

  /// When true, [readToken] answers null, as the real repository does when
  /// the Keychain read fails.
  bool tokenReadsFail = false;

  /// How many upcoming [readToken] calls answer null before reads succeed.
  int failingTokenReads = 0;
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
    if (!servers.any((server) => server.id == activeId)) {
      activeId = profile.id;
    }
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
    tokens.remove(id);
    servers.removeWhere((server) => server.id == id);
    if (servers.isEmpty) {
      activeId = null;
      return;
    }
    if (activeId == id) {
      activeId = servers.first.id;
    }
  }

  @override
  Future<ServerProfile?> getActiveServer() async {
    for (final server in servers) {
      if (server.id == activeId) return server;
    }
    activeId = servers.firstOrNull?.id;
    return servers.firstOrNull;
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
  Future<ConnectionTest> testConnection({
    required String url,
    String? token,
  }) async {
    if (testError case final error?) throw error;
    testedUrls.add(url);
    testedTokens.add(token);
    if (heldTest case final held?) return held.future;
    if (testResultsByURL[url] case final result?) return result;
    return defaultTestResult;
  }

  @override
  Future<String?> readToken(String id) async {
    if (failingTokenReads > 0) {
      failingTokenReads--;
      return null;
    }
    return tokenReadsFail ? null : tokens[id];
  }

  @override
  Future<void> saveToken(String id, String token) async {
    if (saveTokenError case final error?) throw error;
    if (token.isEmpty) {
      tokens.remove(id);
    } else {
      tokens[id] = token;
    }
  }
}
