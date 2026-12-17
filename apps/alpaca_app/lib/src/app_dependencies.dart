import 'package:http/http.dart' as http;
import 'package:hugging_face_client/hugging_face_client.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_data/models_data.dart';
import 'package:models_domain/models_domain.dart';
import 'package:ollama_client/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servers_data/servers_data.dart';
import 'package:servers_domain/servers_domain.dart';

/// Composition root: builds the app's dependencies at startup (or after an
/// active-server switch, via [create]).
class AppDependencies {
  const AppDependencies({
    required this.serverRepository,
    required this.modelRepository,
    this.catalogRepository,
  });

  /// The servers feature's repository (profiles + active server).
  final ServerRepository serverRepository;

  /// The models feature's repository, backed by the active profile's backend.
  final ModelRepository modelRepository;

  /// Where the models screen searches for models to pull. It does not
  /// depend on the active server: both backends pull from Hugging Face.
  final ModelCatalogRepository? catalogRepository;

  /// Resolves the active server profile and builds the feature
  /// repositories for its backend type (S3: one shared client per active
  /// server).
  ///
  /// [httpClient] replaces the transport of the backend clients, for tests.
  static Future<AppDependencies> create({http.Client? httpClient}) async {
    final prefs = await SharedPreferences.getInstance();
    final serverRepository = ServerRepositoryImpl(prefs);
    final active = await serverRepository.getActiveServer();
    final baseUrl = Uri.parse(active.url);
    final modelRepository = switch (active.backendType) {
      .ollama => _ollamaRepository(baseUrl, httpClient),
      .lmStudio => _lmStudioRepository(baseUrl, httpClient),
    };
    return AppDependencies(
      serverRepository: serverRepository,
      modelRepository: modelRepository,
      catalogRepository: httpClient == null
          ? _sharedCatalogRepository
          : HuggingFaceCatalogRepository(HuggingFaceClient(client: httpClient)),
    );
  }
}

/// The catalog does not depend on the active server, so one client serves
/// the app's lifetime instead of a new, never-closed one per [create].
final ModelCatalogRepository _sharedCatalogRepository =
    HuggingFaceCatalogRepository(HuggingFaceClient());

ModelRepository _ollamaRepository(Uri baseUrl, http.Client? httpClient) {
  return ModelRepositoryImpl(OllamaClient(baseUrl, client: httpClient));
}

ModelRepository _lmStudioRepository(Uri baseUrl, http.Client? httpClient) {
  return LmStudioModelRepository(LmStudioClient(baseUrl, client: httpClient));
}
