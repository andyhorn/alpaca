import 'package:chat_data/chat_data.dart';
import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:models_data/models_data.dart';
import 'package:models_domain/models_domain.dart';
import 'package:ollama_client/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servers_data/servers_data.dart';
import 'package:servers_domain/servers_domain.dart';

/// Composition root: builds the app's dependencies at startup (or after a
/// settings change, via [create]).
class AppDependencies {
  const AppDependencies({
    required this.serverUrl,
    required this.ollamaClient,
    required this.serverRepository,
    required this.chatRepository,
    required this.modelRepository,
    required this.chatTools,
  });

  /// The Ollama server URL (the active profile's URL).
  final String serverUrl;

  /// The shared Ollama API client.
  final OllamaClient ollamaClient;

  /// The servers feature's repository (profiles + active server).
  final ServerRepository serverRepository;

  /// The chat feature's repository, backed by [ollamaClient].
  final ChatRepository chatRepository;

  /// The models feature's repository, backed by the same [ollamaClient]
  /// (single shared client).
  final ModelRepository modelRepository;

  /// Tools the chat feature's model may call.
  final List<ChatTool> chatTools;

  /// Resolves the active server profile and builds the client and feature
  /// repositories (S3: one shared client per active server).
  static Future<AppDependencies> create() async {
    final prefs = await SharedPreferences.getInstance();
    final serverRepository = ServerRepositoryImpl(prefs);
    final active = await serverRepository.getActiveServer();
    final client = OllamaClient(Uri.parse(active.url));
    return AppDependencies(
      serverUrl: active.url,
      ollamaClient: client,
      serverRepository: serverRepository,
      chatRepository: ChatRepositoryImpl(
        baseUrl: active.url,
        prefs: prefs,
        client: client,
      ),
      modelRepository: ModelRepositoryImpl(client),
      chatTools: [
        WebFetchTool(
          // Browser builds can only fetch CORS-permitting pages, so web runs
          // route web_fetch through the relay configured under
          // [webFetchProxyKey]; native builds fetch directly.
          proxyTemplate: kIsWeb ? prefs.getString(webFetchProxyKey) : null,
        ),
      ],
    );
  }
}

/// The [SharedPreferences] key for the web_fetch CORS-proxy template, e.g.
/// `http://localhost:8787/?url={url}` (web only; see `scripts/cors_proxy.dart`).
const String webFetchProxyKey = 'web_fetch_proxy';
