import 'package:ollama_client/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Composition root: builds the app's dependencies at startup.
class AppDependencies {
  const AppDependencies({
    required this.serverUrl,
    required this.ollamaClient,
  });

  /// The Ollama server URL (from preferences, or the default).
  final String serverUrl;

  /// The shared Ollama API client.
  final OllamaClient ollamaClient;

  /// Reads the server URL from [SharedPreferences] and builds the client.
  static Future<AppDependencies> create() async {
    final prefs = await SharedPreferences.getInstance();
    final serverUrl = prefs.getString(serverUrlKey) ?? defaultServerUrl;
    return AppDependencies(
      serverUrl: serverUrl,
      ollamaClient: OllamaClient(Uri.parse(serverUrl)),
    );
  }
}

/// The [SharedPreferences] key for the Ollama server URL.
const String serverUrlKey = 'ollama_server_url';

/// The default Ollama server URL.
const String defaultServerUrl = 'http://localhost:11434';
