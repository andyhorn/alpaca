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
  BackendType? testedBackendType;
  BackendType? addedBackendType;
  ConnectionTest nextTestResult = ConnectionTest.success(
    version: '0.40.11',
    latency: const Duration(milliseconds: 5),
  );
  Stream<DiscoveredServer>? discoveryStream;

  @override
  Future<List<ServerProfile>> listServers() async => List.of(profiles);

  @override
  Future<ServerProfile> addServer({
    required String name,
    required String url,
    BackendType backendType = BackendType.ollama,
  }) async {
    addedName = name;
    addedUrl = url;
    addedBackendType = backendType;
    final profile = ServerProfile(
      id: 'new-${profiles.length}',
      name: name,
      url: url,
      addedAt: DateTime.utc(2026, 11, 6),
      backendType: backendType,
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
  Future<ServerProfile> getActiveServer() async {
    return profiles.firstWhere(
      (profile) => profile.id == activeId,
      orElse: () => profiles.first,
    );
  }

  @override
  Future<void> setActiveServer(String id) async {
    activatedId = id;
    activeId = id;
  }

  String? modelNamesServerId;

  @override
  Future<List<String>> listModelNames(String serverId) async {
    modelNamesServerId = serverId;
    return const ['llama3'];
  }

  @override
  Future<ConnectionTest> testConnection({
    required String url,
    required BackendType backendType,
  }) async {
    testedUrl = url;
    testedBackendType = backendType;
    return nextTestResult;
  }

  @override
  Stream<DiscoveredServer> discoverServers() {
    discoveryStream = Stream.fromIterable([
      DiscoveredServer(
        host: '192.168.1.100',
        discoveredAt: DateTime.now(),
        version: '0.40.11',
        latency: const Duration(milliseconds: 50),
      ),
    ]);
    return discoveryStream!;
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

      final result = await useCase(name: 'LAN box', url: 'http://10.0.0.5:11434');

      expect(repository.addedName, equals('LAN box'));
      expect(repository.addedUrl, equals('http://10.0.0.5:11434'));
      expect(result.name, equals('LAN box'));
      expect(result.id, isNotEmpty);
      expect(repository.addedBackendType, equals(BackendType.ollama));
    });

    test('forwards the backend type', () async {
      final useCase = AddServer(repository);

      final result = await useCase(
        name: 'Studio',
        url: 'http://10.0.0.5:1234',
        backendType: BackendType.lmStudio,
      );

      expect(repository.addedBackendType, equals(BackendType.lmStudio));
      expect(result.backendType, equals(BackendType.lmStudio));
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

      expect(result.id, equals('seed'));
    });
  });

  group('SetActiveServer', () {
    test('forwards the id to the repository', () async {
      final useCase = SetActiveServer(repository);

      await useCase('seed');

      expect(repository.activatedId, equals('seed'));
    });
  });

  group('system prompt configuration', () {
    test('GetSystemPromptConfiguration returns the profile prompts', () async {
      const prompts = SystemPromptConfiguration(globalPrompt: 'Be brief.');
      repository.profiles[0] = repository.profiles[0].copyWith(
        prompts: prompts,
      );

      final result = await GetSystemPromptConfiguration(repository)('seed');

      expect(result, equals(prompts));
    });

    test('UpdateSystemPromptConfiguration saves the new prompts', () async {
      const prompts = SystemPromptConfiguration(
        modelPrompts: {'llama3': 'Be formal.'},
      );

      final updated = await UpdateSystemPromptConfiguration(repository)(
        'seed',
        prompts,
      );

      expect(updated.prompts, equals(prompts));
      expect(repository.updatedProfile?.prompts, equals(prompts));
    });
  });

  group('ListServerModelNames', () {
    test('forwards the server id and returns the names', () async {
      final useCase = ListServerModelNames(repository);

      final names = await useCase('seed');

      expect(repository.modelNamesServerId, equals('seed'));
      expect(names, equals(['llama3']));
    });
  });

  group('TestServerConnection', () {
    test('forwards the url and returns the result', () async {
      final useCase = TestServerConnection(repository);

      final result = await useCase(
        url: 'http://localhost:11434',
        backendType: BackendType.ollama,
      );

      expect(repository.testedUrl, equals('http://localhost:11434'));
      expect(repository.testedBackendType, equals(BackendType.ollama));
      expect(result.reachable, isTrue);
      expect(result.version, equals('0.40.11'));
    });

    test('returns failure results unchanged', () async {
      repository.nextTestResult =
          ConnectionTest.failure('Failed to reach Ollama server');
      final useCase = TestServerConnection(repository);

      final result = await useCase(
        url: 'http://nope:11434',
        backendType: BackendType.ollama,
      );

      expect(result.reachable, isFalse);
      expect(result.error, contains('Failed to reach'));
    });
  });
}
