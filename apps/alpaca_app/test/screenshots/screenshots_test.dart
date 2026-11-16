@Tags(['screenshots', 'skip_very_good_optimization'])
library;

import 'dart:async';
import 'dart:io';

import 'package:alpaca_app/src/views/home_view.dart';
import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/chat_presentation.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart' as md;
import 'package:models_presentation/models_presentation.dart';
import 'package:patch/patch.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:servers_presentation/servers_presentation.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../../features/chat/chat_presentation/test/support/fake_chat_repository.dart';
import '../../../../features/models/models_presentation/test/support/fake_model_repository.dart'
    as fm;
import '../../../../features/servers/servers_presentation/test/support/fake_server_repository.dart';

final _flutterRoot =
    Platform.environment['FLUTTER_ROOT'] ??
    (throw StateError(
      'FLUTTER_ROOT is not set; run this through flutter test',
    ));

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  const kit = '../../shared/ui_kit/assets/fonts';
  await _loadFont('packages/ui_kit/Figtree', [
    '$kit/figtree/Figtree-Regular.ttf',
    '$kit/figtree/Figtree-Medium.ttf',
    '$kit/figtree/Figtree-Bold.ttf',
  ]);
  await _loadFont('packages/ui_kit/GeistMono', [
    '$kit/geist_mono/GeistMono-Regular.ttf',
  ]);
  final material = '$_flutterRoot/bin/cache/artifacts/material_fonts';
  await _loadFont('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
  await _loadFont('Roboto', [
    '$material/Roboto-Regular.ttf',
    '$material/Roboto-Medium.ttf',
    '$material/Roboto-Bold.ttf',
  ]);
}

typedef _Scene = Future<void> Function(WidgetTester tester, ThemeData theme);

const _boundaryKey = Key('screenshot-boundary');

class _ScreenshotApp extends StatelessWidget {
  const _ScreenshotApp(this.theme, this.home);

  final ThemeData theme;
  final Widget home;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: _boundaryKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: home,
      ),
    );
  }
}

Future<void> _settleFor(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

// Fixed so relative timestamps ("5m ago") render identically on every run.
final _now = DateTime(2026, 11, 9, 12);

List<OllamaModel> _chatModels() {
  OllamaModel model(String name, int size) => OllamaModel(
    name: name,
    model: name,
    modifiedAt: DateTime(2026, 11, 1),
    size: size,
    digest: 'digest-$name',
  );
  return [
    model('llama3.2:3b', 2019393189),
    model('qwen2.5-coder:7b', 4683087332),
  ];
}

ChatSession _proxySession() {
  return ChatSession(
    id: 'proxy',
    model: 'llama3.2:3b',
    title: 'Proxy chat',
    messages: [
      Message(role: Role.user, content: 'Can you check my proxy template?'),
      Message(
        role: Role.assistant,
        content: 'Your template has {url}, so it is valid.',
        thinking:
            'The user wants the proxy template checked. It must contain {url}.',
      ),
    ],
    createdAt: DateTime(2026, 11, 9, 9),
  );
}

ChatSession _listSession(String id, String title, String model, Duration ago) {
  return ChatSession(
    id: id,
    model: model,
    title: title,
    messages: [Message(role: Role.user, content: title)],
    createdAt: _now.subtract(ago),
    updatedAt: _now.subtract(ago),
  );
}

FakeChatRepository _sessionsRepo() {
  return FakeChatRepository()
    ..storedSessions = [
      _listSession(
        's1',
        'Debugging the proxy',
        'llama3.2:3b',
        const Duration(minutes: 5),
      ),
      _listSession('s2', '', 'llama3.2:3b', const Duration(hours: 2)),
      _listSession(
        's3',
        'Summarise release notes',
        'qwen2.5-coder:7b',
        const Duration(days: 1),
      ),
      _listSession(
        's4',
        'Context length question',
        'llama3.2:3b',
        const Duration(days: 4),
      ),
    ];
}

const _ollama = md.ModelCapabilities(
  canPull: true,
  canDelete: true,
  canManageLoad: false,
);
const _lmStudio = md.ModelCapabilities(
  canPull: false,
  canDelete: false,
  canManageLoad: true,
);

List<md.OllamaModel> _modelList() {
  return [
    fm
        .testModel('llama3.2:3b', parameterSize: '3.2B', size: 2019393189)
        .copyWith(
          maxContextLength: const Value(131072),
          instances: const [
            md.ModelInstance(id: 'llama3.2:3b', contextLength: 4096),
          ],
        ),
    fm
        .testModel(
          'qwen2.5-coder:7b',
          family: 'qwen2',
          parameterSize: '7.6B',
          size: 4683087332,
        )
        .copyWith(maxContextLength: const Value(32768)),
    fm.testModel(
      'nomic-embed-text',
      family: 'nomic-bert',
      parameterSize: '137M',
      quantizationLevel: 'F16',
      size: 274302450,
    ),
  ];
}

ServerProfile _server(
  String id,
  String name,
  String url, {
  BackendType backendType = .ollama,
}) {
  return ServerProfile(
    id: id,
    name: name,
    url: url,
    addedAt: DateTime.utc(2026, 11, 5),
    backendType: backendType,
  );
}

FakeServerRepository _serversRepo() {
  final repo = FakeServerRepository(
    servers: [
      _server('home', 'Home server', 'http://192.168.1.20:11434'),
      _server(
        'studio',
        'Studio box',
        'http://192.168.1.30:1234',
        backendType: .lmStudio,
      ),
      _server('laptop', 'Laptop', 'http://192.168.1.40:11434'),
    ],
  )..activeId = 'home';
  repo.testResultsByURL['http://192.168.1.30:1234'] = ConnectionTest.success(
    version: '',
    latency: const Duration(milliseconds: 18),
  );
  repo.testResultsByURL['http://192.168.1.40:11434'] = ConnectionTest.failure(
    'Failed to reach Ollama server at http://192.168.1.40:11434',
  );
  return repo;
}

class _EmptyServerRepository extends FakeServerRepository {
  _EmptyServerRepository() : super(servers: []);

  @override
  Future<ServerProfile> getActiveServer() async =>
      _server('none', 'None', 'http://localhost:11434');
}

class _DiscoveringServerRepository extends FakeServerRepository {
  @override
  Stream<DiscoveredServer> discoverServers() async* {
    final now = DateTime(2026, 11, 9);
    yield DiscoveredServer(
      host: 'mac-studio.local',
      ip: '192.168.1.30',
      discoveredAt: now,
      isOllama: true,
      version: '0.40.11',
      latency: const Duration(milliseconds: 14),
    );
    yield DiscoveredServer(
      host: 'printer.local',
      ip: '192.168.1.60',
      discoveredAt: now,
      isOllama: false,
    );
  }
}

class _ServersScene extends StatelessWidget {
  const _ServersScene(this.repository);

  final FakeServerRepository repository;

  @override
  Widget build(BuildContext context) {
    return ServersScreen(
      repository: repository,
      onActiveChanged: () {},
      onOpenPrompts: (serverId) => showSystemPromptSettingsDialog(
        context,
        repository: repository,
        serverId: serverId,
      ),
    );
  }
}

final Map<String, _Scene> _scenes = {
  'home': (tester, theme) async {
    await tester.pumpWidget(_ScreenshotApp(theme, const HomeView()));
    await tester.pumpAndSettle();
  },
  'chat': (tester, theme) async {
    final gate = Completer<void>();
    final repo =
        FakeChatRepository(
            models: _chatModels(),
            storedModel: 'llama3.2:3b',
            chunks: const ['Checking the port', ' now'],
          )
          ..storedSessions = [_proxySession()]
          ..chunkGate = gate;
    await tester.pumpWidget(
      _ScreenshotApp(
        theme,
        ChatScreen(repository: repo, sessionId: 'proxy', onNewChat: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'And the port?');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
    });
  },
  'chat-empty': (tester, theme) async {
    final repo = FakeChatRepository(
      models: _chatModels(),
      storedModel: 'llama3.2:3b',
    );
    await tester.pumpWidget(
      _ScreenshotApp(theme, ChatScreen(repository: repo, onNewChat: () {})),
    );
    await tester.pumpAndSettle();
  },
  'chat-no-models': (tester, theme) async {
    final repo = FakeChatRepository(
      listError: Exception(
        'Failed to reach Ollama server at http://192.168.1.20:11434',
      ),
    );
    await tester.pumpWidget(
      _ScreenshotApp(theme, ChatScreen(repository: repo, onNewChat: () {})),
    );
    await tester.pumpAndSettle();
  },
  'sessions': (tester, theme) async {
    await tester.pumpWidget(
      _ScreenshotApp(
        theme,
        ChatSessionsScreen(repository: _sessionsRepo(), onOpenSession: (_) {}),
      ),
    );
    await tester.pumpAndSettle();
  },
  'sessions-empty': (tester, theme) async {
    await tester.pumpWidget(
      _ScreenshotApp(
        theme,
        ChatSessionsScreen(
          repository: FakeChatRepository(),
          onOpenSession: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  },
  'sessions-error': (tester, theme) async {
    final repo = FakeChatRepository()
      ..loadSessionsError = 'Could not read saved chats.';
    await tester.pumpWidget(
      _ScreenshotApp(
        theme,
        ChatSessionsScreen(repository: repo, onOpenSession: (_) {}),
      ),
    );
    await tester.pumpAndSettle();
  },
  'dialog-delete-chat': (tester, theme) async {
    await tester.pumpWidget(
      _ScreenshotApp(
        theme,
        ChatSessionsScreen(repository: _sessionsRepo(), onOpenSession: (_) {}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chat options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
  },
  'models': (tester, theme) async {
    final repo = fm.FakeModelRepository(
      models: _modelList(),
      capabilities: _lmStudio,
    );
    await tester.pumpWidget(
      _ScreenshotApp(theme, ModelsScreen(repository: repo)),
    );
    await tester.pumpAndSettle();
  },
  'models-empty': (tester, theme) async {
    final repo = fm.FakeModelRepository(capabilities: _ollama);
    await tester.pumpWidget(
      _ScreenshotApp(theme, ModelsScreen(repository: repo)),
    );
    await tester.pumpAndSettle();
  },
  'models-pulling': (tester, theme) async {
    final controller = StreamController<md.PullProgress>();
    addTearDown(controller.close);
    final repo = fm.FakeModelRepository(
      models: _modelList().take(2).toList(),
      capabilities: _ollama,
      pullStream: (_) => controller.stream,
    );
    await tester.pumpWidget(
      _ScreenshotApp(theme, ModelsScreen(repository: repo)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('pull-name-field')),
      'llama3:8b',
    );
    await tester.tap(find.text('Pull'));
    await tester.pump();
    controller.add(
      const md.PullProgress(
        status: 'pulling 6a0746a1ec1a',
        total: 4661211424,
        completed: 1957708798,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  },
  'dialog-load-model': (tester, theme) async {
    final repo = fm.FakeModelRepository(
      models: _modelList(),
      capabilities: _lmStudio,
    );
    await tester.pumpWidget(
      _ScreenshotApp(theme, ModelsScreen(repository: repo)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Load').first);
    await tester.pumpAndSettle();
  },
  'servers': (tester, theme) async {
    await tester.pumpWidget(
      _ScreenshotApp(theme, _ServersScene(_serversRepo())),
    );
    await _settleFor(tester);
  },
  'servers-empty': (tester, theme) async {
    final repo = _EmptyServerRepository();
    await tester.pumpWidget(_ScreenshotApp(theme, _ServersScene(repo)));
    await _settleFor(tester);
  },
  'servers-discovered': (tester, theme) async {
    final repo = _DiscoveringServerRepository();
    await tester.pumpWidget(
      _ScreenshotApp(
        theme,
        Scaffold(
          appBar: AppBar(title: const Text('Servers')),
          body: BlocProvider(
            create: (_) =>
                ServerDiscoveryBloc(repo)..add(const DiscoveryStarted()),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.mdLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Discover Servers',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const ServerDiscoveryView(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await _settleFor(tester);
  },
  'dialog-add-server': (tester, theme) async {
    await tester.pumpWidget(
      _ScreenshotApp(theme, _ServersScene(_serversRepo())),
    );
    await _settleFor(tester);
    await tester.tap(find.text('Add server'));
    await tester.pumpAndSettle();
  },
  'dialog-system-prompt': (tester, theme) async {
    final repo = _serversRepo();
    repo.servers[0] = repo.servers[0].copyWith(
      prompts: const SystemPromptConfiguration(
        globalPrompt: 'Answer briefly. Prefer code over prose.',
      ),
    );
    repo.modelNames = const ['llama3.2:3b', 'qwen2.5-coder:7b'];
    await tester.pumpWidget(_ScreenshotApp(theme, _ServersScene(repo)));
    await _settleFor(tester);
    await tester.tap(find.byTooltip('More actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('System prompt'));
    await tester.pumpAndSettle();
  },
};

class _Capture {
  const _Capture(this.scene, this.mode, this.size, {this.suffix = ''});

  final String scene;
  final String mode;
  final Size size;
  final String suffix;

  String get name => '$scene$suffix-$mode';
}

const _phone = Size(390, 844);
const _wide = Size(1024, 768);

void main() {
  setUpAll(_loadFonts);

  final themes = {'light': AppTheme.lightTheme, 'dark': AppTheme.darkTheme};
  final only = Platform.environment['SCENES']?.split(',');

  final captures = [
    for (final scene in _scenes.keys)
      for (final mode in themes.keys) _Capture(scene, mode, _phone),
    const _Capture('chat', 'light', _wide, suffix: '-wide'),
    const _Capture('servers', 'light', _wide, suffix: '-wide'),
  ];

  for (final capture in captures) {
    if (only != null && !only.contains(capture.scene)) continue;
    testWidgets(capture.name, (tester) async {
      tester.view.physicalSize = capture.size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      // The binding rejects a changed flag as soon as the body returns, before
      // any addTearDown callback runs, so it is restored here.
      debugDisableShadows = false;
      try {
        await withClock(Clock.fixed(_now), () async {
          await _scenes[capture.scene]!(tester, themes[capture.mode]!);
          await expectLater(
            find.byKey(_boundaryKey),
            matchesGoldenFile('out/${capture.name}.png'),
          );
        });
      } finally {
        debugDisableShadows = true;
      }
    });
  }
}
