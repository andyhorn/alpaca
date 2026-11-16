import 'package:models_domain/models_domain.dart';
import 'package:patch/patch.dart';

/// Immutable state rendered by `CatalogView`.
class CatalogState {
  const CatalogState({
    this.query = '',
    this.isSearching = false,
    this.results = const [],
    this.searchError,
    this.openRepo,
    this.isLoadingQuantizations = false,
    this.quantizations = const [],
    this.quantizationsError,
  });

  /// The latest query typed; results for any other query are dropped.
  final String query;

  final bool isSearching;
  final List<CatalogModel> results;
  final String? searchError;

  /// The repo whose quantizations the picker shows.
  final String? openRepo;

  final bool isLoadingQuantizations;
  final List<CatalogQuantization> quantizations;
  final String? quantizationsError;

  bool get hasQuery => query.trim().isNotEmpty;

  CatalogState copyWith({
    String? query,
    bool? isSearching,
    List<CatalogModel>? results,
    Patch<String?> searchError = const Unchanged(),
    Patch<String?> openRepo = const Unchanged(),
    bool? isLoadingQuantizations,
    List<CatalogQuantization>? quantizations,
    Patch<String?> quantizationsError = const Unchanged(),
  }) {
    return CatalogState(
      query: query ?? this.query,
      isSearching: isSearching ?? this.isSearching,
      results: results ?? this.results,
      searchError: searchError.resolve(this.searchError),
      openRepo: openRepo.resolve(this.openRepo),
      isLoadingQuantizations:
          isLoadingQuantizations ?? this.isLoadingQuantizations,
      quantizations: quantizations ?? this.quantizations,
      quantizationsError: quantizationsError.resolve(this.quantizationsError),
    );
  }
}
