import 'package:chat_data/chat_data.dart';
import 'package:chat_domain/chat_domain.dart';
import 'package:ollama_client/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Composition root: builds the app's dependencies at startup.
class AppDependencies {
  const AppDependencies({
    required this.serverUrl,
    required this.ollamaClient,
    required this.chatRepository,
    required this.chatTools,
  });

  /// The Ollama server URL (from preferences, or the default).
  final String serverUrl;

  /// The shared Ollama API client.
  final OllamaClient ollamaClient;

  /// The chat feature's repository, backed by [ollamaClient].
  final ChatRepository chatRepository;

  /// Tools the chat feature's model may call.
  final List<ChatTool> chatTools;

  /// Reads the server URL from [SharedPreferences] and builds the client and
  /// feature repositories.
  static Future<AppDependencies> create() async {
    final prefs = await SharedPreferences.getInstance();
    final serverUrl = prefs.getString(serverUrlKey) ?? defaultServerUrl;
    final client = OllamaClient(Uri.parse(serverUrl));
    return AppDependencies(
      serverUrl: serverUrl,
      ollamaClient: client,
      chatRepository: ChatRepositoryImpl(
        baseUrl: serverUrl,
        prefs: prefs,
        client: client,
      ),
      chatTools: [WebFetchTool()],
    );
  }
}

/// The [SharedPreferences] key for the Ollama server URL.
const String serverUrlKey = 'ollama_server_url';

/// The default Ollama server URL.
const String defaultServerUrl = 'http://localhost:11434';
