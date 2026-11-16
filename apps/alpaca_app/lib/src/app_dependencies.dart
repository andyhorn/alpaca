import 'package:chat_data/chat_data.dart';
import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:hugging_face_client/hugging_face_client.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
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
    required this.serverRepository,
    required this.chatRepository,
    required this.modelRepository,
    required this.chatTools,
    this.catalogRepository,
  });

  /// The servers feature's repository (profiles + active server).
  final ServerRepository serverRepository;

  /// The chat feature's repository, backed by the active profile's backend.
  final ChatRepository chatRepository;

  /// The models feature's repository, backed by the same backend client as
  /// [chatRepository].
  final ModelRepository modelRepository;

  /// Tools the chat feature's model may call.
  final List<ChatTool> chatTools;

  /// Where the models screen searches for models to pull. It does not
  /// depend on the active server: both backends pull from Hugging Face.
  final ModelCatalogRepository? catalogRepository;

  /// Resolves the active server profile and builds the feature
  /// repositories for its backend type (S3: one shared client per active
  /// server).
  ///
  /// [unreachableHint] is appended to LM Studio network errors; it defaults
  /// to the CORS advice on web and to nothing elsewhere. [httpClient]
  /// replaces the transport of the backend clients, for tests.
  static Future<AppDependencies> create({
    String? unreachableHint = kIsWeb ? lmStudioCorsHint : null,
    http.Client? httpClient,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final serverRepository = ServerRepositoryImpl(
      prefs,
      unreachableHint: unreachableHint,
    );
    final active = await serverRepository.getActiveServer();
    final baseUrl = Uri.parse(active.url);
    final (
      ChatBackend chatBackend,
      ModelRepository modelRepository,
    ) = switch (active.backendType) {
      .ollama => _ollamaBackend(baseUrl, httpClient),
      .lmStudio => _lmStudioBackend(baseUrl, unreachableHint, httpClient),
    };
    return AppDependencies(
      serverRepository: serverRepository,
      chatRepository: ChatRepositoryImpl(
        baseUrl: active.url,
        prefs: prefs,
        backend: chatBackend,
      ),
      modelRepository: modelRepository,
      catalogRepository: httpClient == null
          ? _sharedCatalogRepository
          : HuggingFaceCatalogRepository(HuggingFaceClient(client: httpClient)),
      chatTools: [
        WebFetchTool(
          // Browser builds can only fetch CORS-permitting pages, so web runs
          // route web_fetch through the relay configured under
          // [webFetchProxyKey]; native builds fetch directly.
          proxyTemplate: kIsWeb ? prefs.getString(webFetchProxyKey) : null,
        ),
        CurrentDatetimeTool(),
        const CalculatorTool(),
        const UnitConvertTool(),
        ?_webSearchTool(prefs, httpClient),
      ],
    );
  }
}

/// The catalog does not depend on the active server, so one client serves
/// the app's lifetime instead of a new, never-closed one per [create].
final ModelCatalogRepository _sharedCatalogRepository =
    HuggingFaceCatalogRepository(HuggingFaceClient());

/// The [SharedPreferences] key for the web_fetch CORS-proxy template, e.g.
/// `http://localhost:8787/?url={url}` (web only; see `scripts/cors_proxy.dart`).
const String webFetchProxyKey = 'web_fetch_proxy';

/// The [SharedPreferences] key for the selected web_search provider:
/// [webSearchProviderExa] or [webSearchProviderBrave]. Absent means off.
const String webSearchProviderKey = 'web_search_provider';

/// The [webSearchProviderKey] value that selects Exa.
const String webSearchProviderExa = 'exa';

/// The [webSearchProviderKey] value that selects Brave.
const String webSearchProviderBrave = 'brave';

/// The [SharedPreferences] key for the user's Exa API key.
const String webSearchExaKeyKey = 'web_search_exa_key';

/// The [SharedPreferences] key for the user's Brave Search API key.
const String webSearchBraveKeyKey = 'web_search_brave_key';

/// Advice shown on web when LM Studio cannot be reached, because the browser
/// needs the server's CORS setting on.
const String lmStudioCorsHint =
    'Turn on Enable CORS in LM Studio, then check the address.';

// Browser CORS for the search APIs is unverified, so web builds skip the tool.
WebSearchTool? _webSearchTool(
  SharedPreferences prefs,
  http.Client? httpClient,
) {
  if (kIsWeb) return null;
  final providerName = prefs.getString(webSearchProviderKey);
  final apiKey = switch (providerName) {
    webSearchProviderExa => prefs.getString(webSearchExaKeyKey),
    webSearchProviderBrave => prefs.getString(webSearchBraveKeyKey),
    _ => null,
  }?.trim();
  if (apiKey == null || apiKey.isEmpty) return null;
  final SearchProvider provider = providerName == webSearchProviderExa
      ? ExaSearchProvider(apiKey: apiKey, client: httpClient)
      : BraveSearchProvider(apiKey: apiKey, client: httpClient);
  return WebSearchTool(provider);
}

(ChatBackend, ModelRepository) _ollamaBackend(
  Uri baseUrl,
  http.Client? httpClient,
) {
  final client = OllamaClient(baseUrl, client: httpClient);
  return (OllamaChatBackend(client), ModelRepositoryImpl(client));
}

(ChatBackend, ModelRepository) _lmStudioBackend(
  Uri baseUrl,
  String? unreachableHint,
  http.Client? httpClient,
) {
  final client = LmStudioClient(
    baseUrl,
    unreachableHint: unreachableHint,
    client: httpClient,
  );
  return (LmStudioChatBackend(client), LmStudioModelRepository(client));
}
