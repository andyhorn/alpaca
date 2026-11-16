import 'package:hugging_face_client/hugging_face_client.dart';
import 'package:models_domain/models_domain.dart';

import '../mappers/catalog_mapper.dart';

/// Searches Hugging Face for GGUF models, which both Ollama and LM Studio
/// can pull.
class HuggingFaceCatalogRepository implements ModelCatalogRepository {
  HuggingFaceCatalogRepository(this._client);

  final HuggingFaceClient _client;

  @override
  Future<List<CatalogModel>> search(String query) async {
    final dtos = await _client.searchModels(query);
    return [for (final dto in dtos) CatalogMapper.modelFromDto(dto)];
  }

  @override
  Future<List<CatalogQuantization>> quantizations(String repoId) async {
    final files = await _client.listFiles(repoId);
    return CatalogMapper.quantizationsFromFiles(files);
  }
}
