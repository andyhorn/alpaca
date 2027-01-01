import 'package:alpaca_app/src/app.dart';
import 'package:alpaca_app/src/app_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:models_domain/models_domain.dart' as md;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servers_domain/servers_domain.dart';

class _FakeModelRepository implements md.ModelRepository {
  _FakeModelRepository({this.models = const []});

  final List<md.Model> models;

  @override
  Future<List<md.Model>> listModels() async => models;

  @override
  Stream<md.PullProgress> pullModel(String name) => const Stream.empty();

  @override
  Stream<md.PullProgress> pullFromHuggingFace(
    String repoId, {
    String? quantization,
  }) => const Stream.empty();

  @override
  Future<md.ModelInstance> loadModel(String name, int contextLength) async {
    return md.ModelInstance(id: name, contextLength: contextLength);
  }

  @override
  Future<void> unloadModel(String instanceId) async {}

  @override
  Future<void> deleteModel(String name) async {}
}

md.Model _testModel(String name) {
  return md.Model(
    name: name,
    model: name,
    modifiedAt: DateTime.utc(2026, 1, 1),
    size: 1024,
    digest: 'digest-$name',
  );
}

/// The current route path, read from the live [GoRouter] on a widget under
/// the app.
String _location(WidgetTester tester) {
  final context = tester.element(find.byType(Scaffold));
  return GoRouter.of(context).state.uri.path;
}

/// A hermetic server repository for app-level tests: two profiles, instant
/// successful connection tests, no network.
class _FakeServerRepository implements ServerRepository {
  _FakeServerRepository({required this.activeId});

  final String activeId;

  static List<ServerProfile> get profiles => [
    ServerProfile(
      id: 'local',
      name: 'Local',
      url: 'http://localhost:11434',
      addedAt: DateTime.utc(2026, 11, 5),
    ),
    ServerProfile(
      id: 'lan',
      name: 'LAN box',
      url: 'http://192.168.1.10:11434',
      addedAt: DateTime.utc(2026, 11, 5),
    ),
  ];

  @override
  Future<List<ServerProfile>> listServers() async => List.of(profiles);

  @override
  Future<ServerProfile> addServer({
    required String name,
    required String url,
  }) async {
    return ServerProfile(
      id: 'new',
      name: name,
      url: url,
      addedAt: DateTime.now(),
    );
  }

  @override
  Future<void> updateServer(ServerProfile profile) async {}

  @override
  Future<void> deleteServer(String id) async {}

  @override
  Future<ServerProfile?> getActiveServer() async {
    for (final profile in profiles) {
      if (profile.id == activeId) return profile;
    }
    return profiles.first;
  }

  @override
  Future<void> setActiveServer(String id) async {}

  @override
  Future<ConnectionTest> testConnection({
    required String url,
    String? token,
  }) async {
    return ConnectionTest.success(latency: const Duration(milliseconds: 9));
  }

  @override
  Future<String?> readToken(String id) async => null;

  @override
  Future<void> saveToken(String id, String token) async {}
}

/// A server repository that starts with no profiles; an added server becomes
/// the active one, as the real repository does.
class _EmptyServerRepository implements ServerRepository {
  final List<ServerProfile> _profiles = [];
  String? _activeId;

  @override
  Future<List<ServerProfile>> listServers() async => List.of(_profiles);

  @override
  Future<ServerProfile> addServer({
    required String name,
    required String url,
  }) async {
    final profile = ServerProfile(
      id: 'added',
      name: name,
      url: url,
      addedAt: DateTime.utc(2026, 11, 5),
    );
    _profiles.add(profile);
    _activeId ??= profile.id;
    return profile;
  }

  @override
  Future<void> updateServer(ServerProfile profile) async {}

  @override
  Future<void> deleteServer(String id) async {}

  @override
  Future<ServerProfile?> getActiveServer() async {
    for (final profile in _profiles) {
      if (profile.id == _activeId) return profile;
    }
    return null;
  }

  @override
  Future<void> setActiveServer(String id) async {}

  @override
  Future<ConnectionTest> testConnection({
    required String url,
    String? token,
  }) async {
    return ConnectionTest.success(latency: const Duration(milliseconds: 9));
  }

  @override
  Future<String?> readToken(String id) async => null;

  @override
  Future<void> saveToken(String id, String token) async {}
}

AppDependencies _testDependencies({
  ServerRepository? serverRepository,
  md.ModelRepository? modelRepository,
}) {
  return AppDependencies(
    serverRepository:
        serverRepository ?? _FakeServerRepository(activeId: 'local'),
    modelRepository: modelRepository ?? _FakeModelRepository(),
  );
}

AppDependencies _noServerDependencies([ServerRepository? serverRepository]) {
  return AppDependencies(
    serverRepository: serverRepository ?? _EmptyServerRepository(),
    modelRepository: null,
  );
}

void main() {
  testWidgets('starts at the home view with the Models and Servers tiles', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    expect(find.text('Alpaca'), findsOneWidget);
    expect(find.text('Models'), findsOneWidget);
    expect(find.text('Servers'), findsOneWidget);
    expect(find.text('Chat'), findsNothing);
    expect(find.byTooltip('Settings'), findsNothing);

    final tiles = find.byType(ListTile);
    expect(tester.getSize(tiles.at(0)).height, 80);
    expect(
      tester.getTopLeft(tiles.at(1)).dy - tester.getTopLeft(tiles.at(0)).dy,
      80 + 8,
    );
  });

  testWidgets('navigates to the models screen', (tester) async {
    final deps = _testDependencies(
      modelRepository: _FakeModelRepository(models: [_testModel('llama3')]),
    );

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Models'));
    await tester.pumpAndSettle();

    // The model card shows the name as title and the model id as subtitle.
    expect(find.text('llama3'), findsNWidgets(2));
    expect(find.byKey(const Key('pull-name-field')), findsOneWidget);
  });

  testWidgets('with no servers, Models shows an empty state that leads to '
      'Servers', (tester) async {
    await tester.pumpWidget(AlpacaApp(deps: _noServerDependencies()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Models'));
    await tester.pumpAndSettle();

    expect(
      find.text('Add an LM Studio server to manage its models'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('pull-name-field')), findsNothing);
    expect(_location(tester), '/models');

    await tester.tap(find.text('Go to Servers'));
    await tester.pumpAndSettle();

    expect(_location(tester), '/servers');
    expect(find.text('No servers yet'), findsOneWidget);
  });

  testWidgets('adding the first server reloads dependencies and lists its '
      'models', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final serverRepository = _EmptyServerRepository();
    await tester.pumpWidget(
      AlpacaApp(
        deps: _noServerDependencies(serverRepository),
        depsFactory: () async => AppDependencies(
          serverRepository: serverRepository,
          modelRepository: _FakeModelRepository(models: [_testModel('qwen3')]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Models'));
    await tester.pumpAndSettle();
    expect(
      find.text('Add an LM Studio server to manage its models'),
      findsOneWidget,
    );

    await tester.tap(find.text('Go to Servers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add server'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('server-name-field')),
      'Big Mac',
    );
    await tester.enterText(
      find.byKey(const Key('server-url-field')),
      'bigmac.local',
    );
    await tester.tap(find.byKey(const Key('server-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Big Mac'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Models'));
    await tester.pumpAndSettle();

    expect(find.text('qwen3'), findsNWidgets(2));
    expect(
      find.text('Add an LM Studio server to manage its models'),
      findsNothing,
    );
  });

  testWidgets('navigates to the servers screen', (tester) async {
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();

    expect(find.text('Servers'), findsOneWidget); // app bar title
    expect(find.text('Local'), findsOneWidget);
    expect(find.text('LAN box'), findsOneWidget);
    expect(find.text('Connected · 9 ms'), findsNWidgets(2));
    expect(find.text('Active'), findsOneWidget);
  });

  testWidgets('every screen below Home shows a back arrow that returns', (
    tester,
  ) async {
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsNothing);

    Future<void> expectBackTo(String parent) async {
      expect(find.byType(BackButton), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(_location(tester), parent);
    }

    await tester.tap(find.text('Models'));
    await tester.pumpAndSettle();
    await expectBackTo('/');

    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    await expectBackTo('/');
  });

  testWidgets('switching the active server keeps the current route', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var reloads = 0;
    final deps = _testDependencies(
      serverRepository: _FakeServerRepository(activeId: 'local'),
    );

    await tester.pumpWidget(
      AlpacaApp(
        deps: deps,
        depsFactory: () async {
          reloads++;
          return _testDependencies(
            serverRepository: _FakeServerRepository(activeId: 'lan'),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    expect(find.text('Local'), findsOneWidget);

    // Activate the LAN box; the app should reload its dependencies in
    // place, not reset navigation to Home.
    await tester.tap(find.byIcon(Icons.bolt_outlined));
    await tester.pumpAndSettle();

    expect(reloads, 1);
    expect(find.text('Alpaca'), findsNothing); // not back on Home
    expect(find.text('Servers'), findsOneWidget); // still on the route
    expect(find.text('Local'), findsOneWidget);
    expect(find.text('LAN box'), findsOneWidget);
    // The marker moved to the LAN box under the reloaded dependencies.
    final lanCard = find.ancestor(
      of: find.text('LAN box'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: lanCard, matching: find.text('Active')),
      findsOneWidget,
    );
  });

  testWidgets('switching the active server reloads the models list', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final deps = _testDependencies(
      modelRepository: _FakeModelRepository(models: [_testModel('llama3')]),
    );

    await tester.pumpWidget(
      AlpacaApp(
        deps: deps,
        depsFactory: () async => _testDependencies(
          serverRepository: _FakeServerRepository(activeId: 'lan'),
          modelRepository: _FakeModelRepository(models: [_testModel('qwen3')]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.bolt_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Models'));
    await tester.pumpAndSettle();

    expect(find.text('qwen3'), findsNWidgets(2));
    expect(find.text('llama3'), findsNothing);
  });
}
