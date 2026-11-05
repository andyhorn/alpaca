import 'package:alpaca_app/src/app.dart';
import 'package:alpaca_app/src/app_dependencies.dart';
import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart' as md;
import 'package:ollama_client/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servers_domain/servers_domain.dart';

class _FakeChatRepository implements ChatRepository {
  @override
  Future<List<OllamaModel>> listModels() async => const [];

  @override
  Stream<ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<Message> history = const [],
    List<ToolSpec> tools = const [],
  }) {
    return const Stream.empty();
  }

  @override
  Future<List<ChatSession>> getChatHistory() async => const [];

  @override
  Future<void> saveChatSession(ChatSession session) async {}

  @override
  Future<void> deleteChatSession(String sessionId) async {}

  @override
  Future<void> clearChatHistory() async {}

  @override
  Future<void> selectModel(String modelName) async {}

  @override
  Future<String?> getSelectedModel() async => null;
}

class _FakeModelRepository implements md.ModelRepository {
  @override
  Future<List<md.OllamaModel>> listModels() async => const [];

  @override
  Stream<md.PullProgress> pullModel(String name) => const Stream.empty();

  @override
  Future<void> deleteModel(String name) async {}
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
  Future<ServerProfile> getActiveServer() async {
    for (final profile in profiles) {
      if (profile.id == activeId) return profile;
    }
    return profiles.first;
  }

  @override
  Future<void> setActiveServer(String id) async {}

  @override
  Future<ConnectionTest> testConnection(String url) async {
    return ConnectionTest.success(
      version: '0.40.11',
      latency: const Duration(milliseconds: 9),
    );
  }
}

AppDependencies _testDependencies({ServerRepository? serverRepository}) {
  return AppDependencies(
    serverUrl: 'http://localhost:11434',
    ollamaClient: OllamaClient(Uri.parse('http://localhost:11434')),
    serverRepository: serverRepository ?? _FakeServerRepository(activeId: 'local'),
    chatRepository: _FakeChatRepository(),
    modelRepository: _FakeModelRepository(),
    chatTools: const [],
  );
}

void main() {
  testWidgets('starts at the home view and navigates to the chat screen',
      (tester) async {
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    expect(find.text('Alpaca'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Models'), findsOneWidget);
    expect(find.text('Servers'), findsOneWidget);

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();

    expect(find.text('No models found'), findsOneWidget);
  });

  testWidgets('navigates to the models screen', (tester) async {
    final deps = _testDependencies(
      serverRepository: _FakeServerRepository(activeId: 'local'),
    );

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Models'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('pull-name-field')), findsOneWidget);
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
    expect(find.text('Ollama 0.40.11 · 9 ms'), findsNWidgets(2));
    expect(find.text('Active'), findsOneWidget);
  });

  testWidgets('the settings action opens the servers screen', (tester) async {
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Local'), findsOneWidget);
    expect(find.text('Add server'), findsOneWidget);
  });

  testWidgets('switching the active server keeps the current route',
      (tester) async {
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
}
