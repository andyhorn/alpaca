import 'package:alpaca_app/src/app.dart';
import 'package:alpaca_app/src/app_dependencies.dart';
import 'package:chat_domain/chat_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ollama_client/ollama_client.dart';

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

void main() {
  testWidgets('starts at the home view and navigates to the chat screen',
      (tester) async {
    final deps = AppDependencies(
      serverUrl: 'http://localhost:11434',
      ollamaClient: OllamaClient(Uri.parse('http://localhost:11434')),
      chatRepository: _FakeChatRepository(),
      chatTools: const [],
    );

    await tester.pumpWidget(AlpacaApp(deps: deps));
    await tester.pumpAndSettle();

    expect(find.text('Alpaca'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();

    expect(find.text('No models found'), findsOneWidget);
  });
}
