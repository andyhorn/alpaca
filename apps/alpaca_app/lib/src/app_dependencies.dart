import 'package:http/http.dart' as http;
import 'package:hugging_face_client/hugging_face_client.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_data/models_data.dart';
import 'package:models_domain/models_domain.dart';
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

  /// The models feature's repository, backed by the active profile; null
  /// when no server is saved.
  final ModelRepository? modelRepository;

  /// Where the models screen searches for models to pull. It does not
  /// depend on the active server.
  final ModelCatalogRepository? catalogRepository;

  /// Resolves the active server profile and builds the feature
  /// repositories (S3: one shared client per active server).
  ///
  /// [httpClient] replaces the transport of the server clients, for tests.
  /// [tokenStore] replaces the Keychain, for tests.
  static Future<AppDependencies> create({
    http.Client? httpClient,
    TokenStore tokenStore = const SecureTokenStore(),
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final serverRepository = ServerRepositoryImpl(prefs, tokenStore);
    final active = await serverRepository.getActiveServer();
    final modelRepository = active == null
        ? null
        : _lmStudioRepository(
            Uri.parse(active.url),
            httpClient,
            () => serverRepository.readToken(active.id),
          );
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

ModelRepository _lmStudioRepository(
  Uri baseUrl,
  http.Client? httpClient,
  Future<String?> Function() tokenProvider,
) {
  return LmStudioModelRepository(
    LmStudioClient(baseUrl, tokenProvider: tokenProvider, client: httpClient),
  );
}
