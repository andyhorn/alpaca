import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';

class _FakeServerRepository implements ServerRepository {
  final List<ServerProfile> profiles = [
    ServerProfile(
      id: 'seed',
      name: 'Local',
      url: 'http://localhost:11434',
      addedAt: DateTime.utc(2026, 11, 5),
    ),
  ];

  String activeId = 'seed';
  String? addedName;
  String? addedUrl;
  ServerProfile? updatedProfile;
  String? deletedId;
  String? activatedId;
  String? testedUrl;
  String? testedToken;
  final Map<String, String> tokens = {};
  ConnectionTest nextTestResult = ConnectionTest.success(
    latency: const Duration(milliseconds: 5),
  );

  @override
  Future<List<ServerProfile>> listServers() async => List.of(profiles);

  @override
  Future<ServerProfile> addServer({
    required String name,
    required String url,
  }) async {
    addedName = name;
    addedUrl = url;
    final profile = ServerProfile(
      id: 'new-${profiles.length}',
      name: name,
      url: url,
      addedAt: DateTime.utc(2026, 11, 6),
    );
    profiles.add(profile);
    return profile;
  }

  @override
  Future<void> updateServer(ServerProfile profile) async {
    updatedProfile = profile;
  }

  @override
  Future<void> deleteServer(String id) async {
    deletedId = id;
    profiles.removeWhere((profile) => profile.id == id);
  }

  @override
  Future<ServerProfile?> getActiveServer() async {
    return profiles.where((profile) => profile.id == activeId).firstOrNull ??
        profiles.firstOrNull;
  }

  @override
  Future<void> setActiveServer(String id) async {
    activatedId = id;
    activeId = id;
  }

  @override
  Future<ConnectionTest> testConnection({
    required String url,
    String? token,
  }) async {
    testedUrl = url;
    testedToken = token;
    return nextTestResult;
  }

  @override
  Future<String?> readToken(String id) async => tokens[id];

  @override
  Future<void> saveToken(String id, String token) async {
    tokens[id] = token;
  }
}

void main() {
  late _FakeServerRepository repository;

  setUp(() {
    repository = _FakeServerRepository();
  });

  group('ListServers', () {
    test('returns profiles from the repository', () async {
      final useCase = ListServers(repository);

      final result = await useCase();

      expect(result, equals(repository.profiles));
    });
  });

  group('AddServer', () {
    test('forwards name and url and returns the stored profile', () async {
      final useCase = AddServer(repository);

      final result = await useCase(
        name: 'LAN box',
        url: 'http://10.0.0.5:11434',
      );

      expect(repository.addedName, equals('LAN box'));
      expect(repository.addedUrl, equals('http://10.0.0.5:11434'));
      expect(result.name, equals('LAN box'));
      expect(result.id, isNotEmpty);
    });
  });

  group('UpdateServer', () {
    test('forwards the profile to the repository', () async {
      final useCase = UpdateServer(repository);
      final profile = repository.profiles.first.copyWith(name: 'Renamed');

      await useCase(profile);

      expect(repository.updatedProfile, equals(profile));
    });
  });

  group('DeleteServer', () {
    test('forwards the id to the repository', () async {
      final useCase = DeleteServer(repository);

      await useCase('seed');

      expect(repository.deletedId, equals('seed'));
    });
  });

  group('GetActiveServer', () {
    test('returns the active profile', () async {
      final useCase = GetActiveServer(repository);

      final result = await useCase();

      expect(result?.id, equals('seed'));
    });

    test('returns null when no profile is saved', () async {
      repository.profiles.clear();
      final useCase = GetActiveServer(repository);

      final result = await useCase();

      expect(result, isNull);
    });
  });

  group('SetActiveServer', () {
    test('forwards the id to the repository', () async {
      final useCase = SetActiveServer(repository);

      await useCase('seed');

      expect(repository.activatedId, equals('seed'));
    });
  });

  group('TestServerConnection', () {
    test('forwards the url and returns the result', () async {
      final useCase = TestServerConnection(repository);

      final result = await useCase(url: 'http://localhost:1234');

      expect(repository.testedUrl, equals('http://localhost:1234'));
      expect(result.reachable, isTrue);
      expect(result.latency, equals(const Duration(milliseconds: 5)));
    });

    test('forwards the token', () async {
      final useCase = TestServerConnection(repository);

      await useCase(url: 'http://localhost:1234', token: 'secret');

      expect(repository.testedToken, equals('secret'));
    });

    test('returns failure results unchanged', () async {
      repository.nextTestResult = ConnectionTest.failure(
        'Failed to reach LM Studio server',
      );
      final useCase = TestServerConnection(repository);

      final result = await useCase(url: 'http://nope:1234');

      expect(result.reachable, isFalse);
      expect(result.error, contains('Failed to reach'));
    });
  });

  group('ReadServerToken and SaveServerToken', () {
    test('save stores a token that read returns', () async {
      await SaveServerToken(repository)('seed', 'secret');

      expect(await ReadServerToken(repository)('seed'), equals('secret'));
    });

    test('read returns null when nothing is saved', () async {
      expect(await ReadServerToken(repository)('seed'), isNull);
    });
  });
}
