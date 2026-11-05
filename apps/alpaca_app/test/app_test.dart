import 'package:alpaca_app/src/app.dart';
import 'package:alpaca_app/src/app_dependencies.dart';
import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart' as md;
import 'package:ollama_client/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  _FakeModelRepository({this.models = const []});

  final List<md.OllamaModel> models;

  @override
  Future<List<md.OllamaModel>> listModels() async => models;

  @override
  Stream<md.PullProgress> pullModel(String name) => const Stream.empty();

  @override
  Future<void> deleteModel(String name) async {}
}

AppDependencies _testDependencies({md.ModelRepository? modelRepository}) {
  return AppDependencies(
    serverUrl: 'http://localhost:11434',
    ollamaClient: OllamaClient(Uri.parse('http://localhost:11434')),
    chatRepository: _FakeChatRepository(),
    modelRepository: modelRepository ?? _FakeModelRepository(),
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

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();

    expect(find.text('No models found'), findsOneWidget);
  });

  testWidgets('navigates to the models screen', (tester) async {
    final deps = _testDependencies(
      modelRepository: _FakeModelRepository(
        models: [
          md.OllamaModel(
            name: 'llama3',
            model: 'llama3',
            modifiedAt: DateTime.utc(2026, 1, 1),
            size: 1024,
            digest: 'digest',
          ),
        ],
      ),
    );

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Models'));
    await tester.pumpAndSettle();

    expect(find.text('llama3'), findsOneWidget);
    expect(find.byKey(const Key('pull-name-field')), findsOneWidget);
  });

  testWidgets('saves a new server URL from settings', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('server-url-field')),
      'http://192.168.1.10:11434',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('ollama_server_url'), 'http://192.168.1.10:11434');
  });

  testWidgets('rejects a malformed server URL without saving', (tester) async {
    SharedPreferences.setMockInitialValues({
      'ollama_server_url': 'http://localhost:11434',
    });
    final deps = _testDependencies();

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('server-url-field')),
      'not a url',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.textContaining('absolute http(s) address'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('ollama_server_url'), 'http://localhost:11434');
  });
}
