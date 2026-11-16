import 'dart:async';

import 'package:models_domain/models_domain.dart';

/// A configurable in-memory [ModelCatalogRepository].
class FakeCatalogRepository implements ModelCatalogRepository {
  FakeCatalogRepository({
    this.results = const {},
    this.quantizationsByRepo = const {},
    this.searchError,
    this.quantizationsError,
  });

  /// Results per query; unknown queries return nothing.
  Map<String, List<CatalogModel>> results;
  Map<String, List<CatalogQuantization>> quantizationsByRepo;
  Object? searchError;
  Object? quantizationsError;

  /// When set, a search for that query waits on it, so tests can make an
  /// older search finish after a newer one.
  final Map<String, Completer<void>> searchGates = {};

  final List<String> searches = [];
  final List<String> openedRepos = [];

  @override
  Future<List<CatalogModel>> search(String query) async {
    searches.add(query);
    if (searchGates[query] case final gate?) await gate.future;
    if (searchError case final error?) throw error;
    return results[query] ?? const [];
  }

  @override
  Future<List<CatalogQuantization>> quantizations(String repoId) async {
    openedRepos.add(repoId);
    if (quantizationsError case final error?) throw error;
    return quantizationsByRepo[repoId] ?? const [];
  }
}
