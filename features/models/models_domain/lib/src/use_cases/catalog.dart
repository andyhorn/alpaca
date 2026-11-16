import '../models/catalog.dart';
import '../models/pull_progress.dart';
import '../repositories/model_catalog_repository.dart';
import '../repositories/model_repository.dart';

class SearchCatalog {
  const SearchCatalog(this.repository);

  final ModelCatalogRepository repository;

  /// A blank [query] returns nothing without calling the catalog.
  Future<List<CatalogModel>> call(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    return repository.search(trimmed);
  }
}

class ListCatalogQuantizations {
  const ListCatalogQuantizations(this.repository);

  final ModelCatalogRepository repository;

  Future<List<CatalogQuantization>> call(String repoId) =>
      repository.quantizations(repoId);
}

class PullCatalogModel {
  const PullCatalogModel(this.repository);

  final ModelRepository repository;

  /// Streams download progress for one quantization of a Hugging Face repo.
  Stream<PullProgress> call(String repoId, {String? quantization}) =>
      repository.pullFromHuggingFace(repoId, quantization: quantization);
}
