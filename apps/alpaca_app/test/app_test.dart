import 'dart:io';

import 'package:alpaca_app/src/app.dart';
import 'package:alpaca_app/src/app_dependencies.dart';
import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:models_domain/models_domain.dart' as md;
import 'package:patch/patch.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servers_domain/servers_domain.dart';

class _FakeChatRepository implements ChatRepository {
  _FakeChatRepository({
    List<OllamaModel>? models,
    List<ChatSession>? storedSessions,
  }) : models = models ?? [_chatModel('llama3')],
       storedSessions = storedSessions ?? [];

  final List<OllamaModel> models;
  final List<ChatSession> storedSessions;

  @override
  Future<List<OllamaModel>> listModels() async => List.of(models);

  @override
  Stream<ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<Message> history = const [],
    List<ToolSpec> tools = const [],
    String? systemPrompt,
  }) {
    return const Stream.empty();
  }

  @override
  Future<List<ChatSession>> getChatHistory() async => List.of(storedSessions);

  @override
  Future<ChatSession?> getChatSession(String sessionId) async {
    for (final session in storedSessions) {
      if (session.id == sessionId) return session;
    }
    return null;
  }

  @override
  Future<void> saveChatSession(ChatSession session) async {
    final stored = session.serverUrl == null
        ? session.copyWith(serverUrl: Value('http://localhost:11434'))
        : session;
    for (var i = 0; i < storedSessions.length; i++) {
      if (storedSessions[i].id == stored.id) {
        storedSessions[i] = stored;
        return;
      }
    }
    storedSessions.add(stored);
  }

  @override
  Future<void> deleteChatSession(String sessionId) async {}

  @override
  Future<void> clearChatHistory() async {}

  @override
  Future<void> selectModel(String modelName) async {}

  @override
  Future<String?> getSelectedModel() async => null;

  @override
  Future<int?> contextLength(String modelName) async => null;
}

class _FakeModelRepository implements md.ModelRepository {
  _FakeModelRepository({this.models = const []});

  final List<md.OllamaModel> models;

  @override
  md.ModelCapabilities get capabilities => const md.ModelCapabilities(
    canPull: true,
    canDelete: true,
    canManageLoad: false,
  );

  @override
  Future<List<md.OllamaModel>> listModels() async => models;

  @override
  Stream<md.PullProgress> pullModel(String name) => const Stream.empty();

  @override
  Stream<md.PullProgress> pullFromHuggingFace(
    String repoId, {
    String? quantization,
  }) => const Stream.empty();

  @override
  Future<void> deleteModel(String name) async {}

  @override
  Future<md.ModelInstance> loadModel(String name, int contextLength) async {
    return md.ModelInstance(id: name, contextLength: contextLength);
  }

  @override
  Future<void> unloadModel(String instanceId) async {}
}

md.OllamaModel _testModel(String name) {
  return md.OllamaModel(
    name: name,
    model: name,
    modifiedAt: DateTime.utc(2026, 1, 1),
    size: 1024,
    digest: 'digest-$name',
  );
}

OllamaModel _chatModel(String name) {
  return OllamaModel(
    name: name,
    model: name,
    modifiedAt: DateTime.utc(2026, 1, 1),
    size: 1024,
    digest: 'digest-$name',
  );
}

ChatSession _testSession({
  required String id,
  required String title,
  List<Message> messages = const [],
}) {
  return ChatSession(
    id: id,
    model: 'llama3',
    title: title,
    messages: messages,
    createdAt: DateTime.now(),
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
    BackendType backendType = .ollama,
  }) async {
    return ServerProfile(
      id: 'new',
      name: name,
      url: url,
      addedAt: DateTime.now(),
      backendType: backendType,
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
  Future<List<String>> listModelNames(String serverId) async => const [];

  @override
  Future<ConnectionTest> testConnection({
    required String url,
    required BackendType backendType,
  }) async {
    return ConnectionTest.success(
      version: '0.40.11',
      latency: const Duration(milliseconds: 9),
    );
  }

  @override
  Stream<DiscoveredServer> discoverServers() {
    return Stream.fromIterable([
      DiscoveredServer(
        host: '192.168.1.100',
        discoveredAt: DateTime.now(),
        version: '0.40.11',
        latency: const Duration(milliseconds: 50),
      ),
    ]);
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

AppDependencies _testDependencies({
  ServerRepository? serverRepository,
  md.ModelRepository? modelRepository,
  ChatRepository? chatRepository,
}) {
  return AppDependencies(
    serverRepository:
        serverRepository ?? _FakeServerRepository(activeId: 'local'),
    chatRepository: chatRepository ?? _FakeChatRepository(),
    modelRepository: modelRepository ?? _FakeModelRepository(),
    chatTools: const [],
  );
}

void main() {
  testWidgets('starts at the home view and navigates to the chat screen', (
    tester,
  ) async {
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    expect(find.text('Alpaca'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Models'), findsOneWidget);
    expect(find.text('Servers'), findsOneWidget);

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();

    expect(find.text('No chats yet'), findsOneWidget);
  });

  testWidgets('opens a stored conversation from the list', (tester) async {
    final deps = _testDependencies(
      chatRepository: _FakeChatRepository(
        storedSessions: [
          _testSession(
            id: 's1',
            title: 'First chat',
            messages: [Message(role: Role.user, content: 'Hello there')],
          ),
        ],
      ),
    );

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(find.text('First chat'), findsOneWidget);

    await tester.tap(find.text('First chat'));
    await tester.pumpAndSettle();

    expect(_location(tester), '/chat/s1');
    expect(find.text('First chat'), findsOneWidget); // app bar title
    expect(find.text('Hello there'), findsOneWidget);
  });

  testWidgets('new chat from the list navigates to /chat/<id>', (tester) async {
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(find.text('No chats yet'), findsOneWidget);

    await tester.tap(find.text('New chat'));
    await tester.pumpAndSettle();

    final location = _location(tester);
    expect(location, startsWith('/chat/'));
    expect(location.length, greaterThan('/chat/'.length));
    expect(find.text('Start a conversation'), findsOneWidget);
  });

  testWidgets('new chat from the conversation starts a fresh session', (
    tester,
  ) async {
    final deps = _testDependencies(
      chatRepository: _FakeChatRepository(
        storedSessions: [
          _testSession(
            id: 's1',
            title: 'First chat',
            messages: [Message(role: Role.user, content: 'Hello there')],
          ),
        ],
      ),
    );

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('First chat'));
    await tester.pumpAndSettle();
    expect(_location(tester), '/chat/s1');

    await tester.tap(find.byTooltip('New chat'));
    await tester.pumpAndSettle();

    final location = _location(tester);
    expect(location, startsWith('/chat/'));
    expect(location, isNot('/chat/s1'));
    expect(find.text('New chat'), findsOneWidget); // app bar title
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

  testWidgets('the settings action opens the settings screen', (tester) async {
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget); // app bar title
    expect(find.text('Web search'), findsOneWidget);
    expect(find.text('Add server'), findsNothing);
  });

  testWidgets('the servers screen renders no settings editor', (tester) async {
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();

    expect(find.text('Add server'), findsOneWidget);
    expect(find.text('Web search'), findsNothing);
  });

  testWidgets('the chat title is not ellipsized beside the back arrow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Ahem, the test default, is 22 px per glyph and would ellipsize any title.
    final figtree = FontLoader('packages/ui_kit/Figtree');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final bytes = File(
        '../../shared/ui_kit/assets/fonts/figtree/Figtree-$weight.ttf',
      ).readAsBytesSync();
      figtree.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await figtree.load();
    final deps = _testDependencies(
      chatRepository: _FakeChatRepository(
        storedSessions: [_testSession(id: 's1', title: 'Proxy chat')],
      ),
    );

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proxy chat'));
    await tester.pumpAndSettle();

    final title = find.descendant(
      of: find.byType(AppBar),
      matching: find.text('Proxy chat'),
    );
    expect(find.byType(BackButton), findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(title);
    expect(paragraph.didExceedMaxLines, isFalse);
  });

  testWidgets('sizes the home tiles and session rows like the board', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deps = _testDependencies(
      chatRepository: _FakeChatRepository(
        storedSessions: [_testSession(id: 's1', title: 'First chat')],
      ),
    );

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    final tiles = find.byType(ListTile);
    expect(tester.getSize(tiles.at(0)).height, 80);
    expect(
      tester.getTopLeft(tiles.at(1)).dy - tester.getTopLeft(tiles.at(0)).dy,
      80 + 8,
    );

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ListTile).first).height, 72);
  });

  testWidgets('every screen below Home shows a back arrow that returns', (
    tester,
  ) async {
    final deps = _testDependencies(
      chatRepository: _FakeChatRepository(
        storedSessions: [_testSession(id: 's1', title: 'First chat')],
      ),
    );

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsNothing);

    Future<void> expectBackTo(String parent) async {
      expect(find.byType(BackButton), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(_location(tester), parent);
    }

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(_location(tester), '/chat');
    await tester.tap(find.text('First chat'));
    await tester.pumpAndSettle();
    expect(_location(tester), '/chat/s1');
    await expectBackTo('/chat');
    await expectBackTo('/');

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

  testWidgets('switching the active server swaps the chat list', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var reloads = 0;
    final deps = _testDependencies(
      serverRepository: _FakeServerRepository(activeId: 'local'),
      chatRepository: _FakeChatRepository(
        storedSessions: [_testSession(id: 's1', title: 'Local chat')],
      ),
    );

    await tester.pumpWidget(
      AlpacaApp(
        deps: deps,
        depsFactory: () async {
          reloads++;
          return _testDependencies(
            serverRepository: _FakeServerRepository(activeId: 'lan'),
            chatRepository: _FakeChatRepository(
              models: [_chatModel('llama3.1')],
              storedSessions: [_testSession(id: 's2', title: 'LAN chat')],
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(find.text('Local chat'), findsOneWidget);

    // The app has no in-UI path from a feature screen to another, so the
    // server switch (S10) is reached through the router directly.
    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/servers');
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.bolt_outlined));
    await tester.pumpAndSettle();
    expect(reloads, 1);

    router.go('/chat');
    await tester.pumpAndSettle();

    // The list remounted with the new server's sessions; the old ones are
    // gone.
    expect(find.text('LAN chat'), findsOneWidget);
    expect(find.text('Local chat'), findsNothing);
  });

  testWidgets('the servers screen opens the system prompt dialog', (
    tester,
  ) async {
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('System prompt'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('System prompt'), findsOneWidget);
  });
}
