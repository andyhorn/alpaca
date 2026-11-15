import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models_domain/models_domain.dart';
import 'package:patch/patch.dart';
import 'package:stream_transform/stream_transform.dart';
import 'package:utils/utils.dart';

import 'catalog_event.dart';
import 'catalog_state.dart';

/// Owns the catalog screen: searching Hugging Face and listing a repo's
/// quantizations. Pulling is not here: the picked quantization goes to
/// `ModelsBloc`, which owns the one active pull.
class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc({
    required this.searchCatalog,
    required this.listQuantizations,
    this.debounce = defaultDebounce,
  }) : super(const CatalogState()) {
    on<CatalogQueryChanged>(
      _onQueryChanged,
      transformer: (events, mapper) =>
          events.debounce(debounce).switchMap(mapper),
    );
    on<CatalogSearchSubmitted>(_onSearchSubmitted);
    on<CatalogRepoOpened>(_onRepoOpened);
  }

  static const defaultDebounce = Duration(milliseconds: 350);

  final SearchCatalog searchCatalog;
  final ListCatalogQuantizations listQuantizations;

  /// How long typing must pause before a search fires.
  final Duration debounce;

  /// The trimmed query of the search in flight or last answered, so the
  /// debounced search that trails an Enter press does not search again.
  /// Cleared on failure, so a retry searches.
  String? _searchedQuery;

  Future<void> _onQueryChanged(
    CatalogQueryChanged event,
    Emitter<CatalogState> emit,
  ) => _search(event.query, emit);

  Future<void> _onSearchSubmitted(
    CatalogSearchSubmitted event,
    Emitter<CatalogState> emit,
  ) => _search(event.query, emit);

  Future<void> _search(String query, Emitter<CatalogState> emit) async {
    final trimmed = query.trim();
    if (trimmed == _searchedQuery) return;
    if (trimmed.isEmpty) {
      _searchedQuery = null;
      emit(
        state.copyWith(
          query: query,
          isSearching: false,
          results: const [],
          searchError: const Value(null),
        ),
      );
      return;
    }
    _searchedQuery = trimmed;
    emit(
      state.copyWith(
        query: query,
        isSearching: true,
        searchError: const Value(null),
      ),
    );
    try {
      final results = await searchCatalog(query);
      // A submitted search and a debounced one can overlap; only the latest
      // query's results are shown.
      if (state.query != query) return;
      emit(state.copyWith(isSearching: false, results: results));
    } catch (error) {
      if (state.query != query) return;
      _searchedQuery = null;
      emit(
        state.copyWith(
          isSearching: false,
          searchError: Value(describeBackendError(error)),
        ),
      );
    }
  }

  Future<void> _onRepoOpened(
    CatalogRepoOpened event,
    Emitter<CatalogState> emit,
  ) async {
    final repoId = event.repoId;
    emit(
      state.copyWith(
        openRepo: Value(repoId),
        isLoadingQuantizations: true,
        quantizations: const [],
        quantizationsError: const Value(null),
      ),
    );
    try {
      final quantizations = await listQuantizations(repoId);
      if (state.openRepo != repoId) return;
      emit(
        state.copyWith(
          isLoadingQuantizations: false,
          quantizations: quantizations,
        ),
      );
    } catch (error) {
      if (state.openRepo != repoId) return;
      emit(
        state.copyWith(
          isLoadingQuantizations: false,
          quantizationsError: Value(describeBackendError(error)),
        ),
      );
    }
  }
}
