import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:models_presentation/models_presentation.dart';
import 'package:ollama_client/ollama_client.dart';

import '../support/fake_catalog_repository.dart';

void main() {
  late FakeCatalogRepository catalog;
  late CatalogBloc bloc;

  setUp(() {
    catalog = FakeCatalogRepository(
      results: {
        'qwen': [const CatalogModel(id: 'unsloth/Qwen3-4B-GGUF')],
        'llama': [const CatalogModel(id: 'bartowski/Llama-3.2-1B-GGUF')],
      },
      quantizationsByRepo: {
        'unsloth/Qwen3-4B-GGUF': [
          const CatalogQuantization(label: 'Q4_K_M', sizeBytes: 2),
        ],
      },
    );
    bloc = CatalogBloc(
      searchCatalog: SearchCatalog(catalog),
      listQuantizations: ListCatalogQuantizations(catalog),
      debounce: const Duration(milliseconds: 10),
    );
    addTearDown(bloc.close);
  });

  Future<CatalogState> settled() =>
      bloc.stream.firstWhere((state) => !state.isSearching);

  test('typing debounces into one search for the last query', () async {
    bloc
      ..add(const CatalogQueryChanged('q'))
      ..add(const CatalogQueryChanged('qw'))
      ..add(const CatalogQueryChanged('qwen'));

    final state = await bloc.stream.firstWhere(
      (state) => !state.isSearching && state.results.isNotEmpty,
    );

    expect(catalog.searches, ['qwen']);
    expect(state.results.single.id, 'unsloth/Qwen3-4B-GGUF');
  });

  test('a submitted search runs at once', () async {
    bloc.add(const CatalogSearchSubmitted('llama'));

    final state = await bloc.stream.firstWhere(
      (state) => state.results.isNotEmpty,
    );

    expect(state.results.single.id, 'bartowski/Llama-3.2-1B-GGUF');
  });

  test('results for an older query are dropped', () async {
    final gate = Completer<void>();
    catalog.searchGates['qwen'] = gate;

    bloc.add(const CatalogSearchSubmitted('qwen'));
    await Future<void>.delayed(Duration.zero);
    bloc.add(const CatalogSearchSubmitted('llama'));
    await bloc.stream.firstWhere((state) => state.results.isNotEmpty);
    gate.complete();
    await Future<void>.delayed(const Duration(milliseconds: 5));

    expect(bloc.state.query, 'llama');
    expect(bloc.state.results.single.id, 'bartowski/Llama-3.2-1B-GGUF');
  });

  test('clearing the query clears results without searching', () async {
    bloc.add(const CatalogSearchSubmitted('qwen'));
    await bloc.stream.firstWhere((state) => state.results.isNotEmpty);

    bloc.add(const CatalogSearchSubmitted('  '));
    final state = await bloc.stream.first;

    expect(state.results, isEmpty);
    expect(state.hasQuery, isFalse);
    expect(catalog.searches, ['qwen']);
  });

  test('Enter after typing does not search twice', () async {
    bloc
      ..add(const CatalogQueryChanged('qwen'))
      ..add(const CatalogSearchSubmitted('qwen'));
    await bloc.stream.firstWhere((state) => state.results.isNotEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(catalog.searches, ['qwen']);
  });

  test('a search cancelled in flight does not strand the spinner', () async {
    final gate = Completer<void>();
    catalog.searchGates['qwen'] = gate;

    bloc.add(const CatalogQueryChanged('qwen'));
    await bloc.stream.firstWhere((state) => state.isSearching);
    // Same text, trailing space: switchMap drops the in-flight handler.
    bloc.add(const CatalogQueryChanged('qwen '));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    gate.complete();

    final state = await bloc.stream.firstWhere(
      (state) => !state.isSearching && state.results.isNotEmpty,
    );
    expect(state.results.single.id, 'unsloth/Qwen3-4B-GGUF');
  });

  test('a retry after a failure searches again', () async {
    catalog.searchError = OllamaNetworkException('offline');
    bloc.add(const CatalogSearchSubmitted('qwen'));
    await settled();

    catalog.searchError = null;
    bloc.add(const CatalogSearchSubmitted('qwen'));
    final state = await bloc.stream.firstWhere(
      (state) => state.results.isNotEmpty,
    );

    expect(catalog.searches, ['qwen', 'qwen']);
    expect(state.searchError, isNull);
  });

  test('a failed search shows the error', () async {
    catalog.searchError = OllamaNetworkException('offline');

    bloc.add(const CatalogSearchSubmitted('qwen'));
    final state = await settled();

    expect(state.searchError, isNotNull);
    expect(state.results, isEmpty);
  });

  test('opening a repo loads its quantizations', () async {
    bloc.add(const CatalogRepoOpened('unsloth/Qwen3-4B-GGUF'));

    final state = await bloc.stream.firstWhere(
      (state) => !state.isLoadingQuantizations,
    );

    expect(state.openRepo, 'unsloth/Qwen3-4B-GGUF');
    expect(state.quantizations.single.label, 'Q4_K_M');
  });

  test('a failed quantization load shows the error', () async {
    catalog.quantizationsError = OllamaNetworkException('offline');

    bloc.add(const CatalogRepoOpened('a/b'));
    final state = await bloc.stream.firstWhere(
      (state) => !state.isLoadingQuantizations,
    );

    expect(state.quantizationsError, isNotNull);
  });
}
