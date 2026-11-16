import '../models/catalog.dart';

/// Searches a public model catalog for models a server can pull.
abstract interface class ModelCatalogRepository {
  /// Model repositories matching [query], most popular first.
  Future<List<CatalogModel>> search(String query);

  /// The quantizations [repoId] offers, smallest first.
  Future<List<CatalogQuantization>> quantizations(String repoId);
}
