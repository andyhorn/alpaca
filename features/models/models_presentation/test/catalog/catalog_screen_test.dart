import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:models_presentation/models_presentation.dart';

import '../support/fake_catalog_repository.dart';
import '../support/fake_model_repository.dart';

void main() {
  FakeCatalogRepository catalogWithQwen() => FakeCatalogRepository(
    results: {
      'qwen': [
        const CatalogModel(
          id: 'unsloth/Qwen3-4B-GGUF',
          downloads: 1250000,
          likes: 420,
          task: 'text-generation',
        ),
      ],
    },
    quantizationsByRepo: {
      'unsloth/Qwen3-4B-GGUF': [
        const CatalogQuantization(label: 'Q4_K_M', sizeBytes: 2500000000),
        const CatalogQuantization(
          label: 'BF16',
          sizeBytes: 8000000000,
          fileCount: 2,
          hasDraftFile: true,
        ),
        const CatalogQuantization(
          label: 'Q8_0',
          sizeBytes: 4300000000,
          hasDraftFile: true,
        ),
      ],
    },
  );

  Future<void> pump(
    WidgetTester tester, {
    required FakeModelRepository repository,
    required FakeCatalogRepository catalog,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ModelsScreen(repository: repository, catalogRepository: catalog),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lets routes and sheets finish animating. Used instead of
  /// pumpAndSettle once a pull runs: the pull card's indeterminate progress
  /// bar animates forever, so the tree never settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(
      find.byKey(const Key('catalog-search-field')),
      query,
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    // Also lets the typing debounce fire, so no timer outlives the test.
    await settle(tester);
  }

  testWidgets('browse, pick a quantization, and pull it', (tester) async {
    final controller = StreamController<PullProgress>();
    addTearDown(controller.close);
    final repository = FakeModelRepository(
      models: [testModel('llama3')],
      pullStream: (_) => controller.stream,
    );
    final catalog = catalogWithQwen();
    await pump(tester, repository: repository, catalog: catalog);

    await tester.tap(find.byKey(const Key('browse-catalog-button')));
    await settle(tester);
    expect(find.text('Browse Hugging Face'), findsOneWidget);

    await search(tester, 'qwen');
    expect(find.text('Qwen3-4B-GGUF'), findsOneWidget);
    expect(
      find.text('unsloth · 1.3M downloads · 420 likes · text-generation'),
      findsOneWidget,
    );

    await tester.tap(find.text('Qwen3-4B-GGUF'));
    await settle(tester);
    expect(catalog.openedRepos, ['unsloth/Qwen3-4B-GGUF']);
    expect(find.text('2.3 GB'), findsOneWidget);
    expect(find.textContaining('Split into 2 files'), findsOneWidget);
    expect(
      find.textContaining('also has a draft model with this label'),
      findsNWidgets(2),
    );
    expect(
      find.textContaining('split models.\nThe repo also has a draft model'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('quantization-Q4_K_M')));
    await settle(tester);

    // Back on the models screen, with the pull in progress.
    expect(find.text('Browse Hugging Face'), findsNothing);
    expect(repository.catalogPulls, [
      (repoId: 'unsloth/Qwen3-4B-GGUF', quantization: 'Q4_K_M'),
    ]);
    expect(find.text('Pulling unsloth/Qwen3-4B-GGUF:Q4_K_M'), findsOneWidget);
  });

  testWidgets('no browse button when the backend cannot pull', (tester) async {
    await pump(
      tester,
      repository: FakeModelRepository(
        models: [testModel('llama3')],
        capabilities: const ModelCapabilities(
          canPull: false,
          canDelete: false,
          canManageLoad: true,
        ),
      ),
      catalog: catalogWithQwen(),
    );

    expect(find.byKey(const Key('browse-catalog-button')), findsNothing);
  });

  testWidgets('no browse button without a catalog', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ModelsScreen(
          repository: FakeModelRepository(models: [testModel('llama3')]),
        ),
      ),
    );
    await settle(tester);

    expect(find.byKey(const Key('browse-catalog-button')), findsNothing);
  });

  testWidgets('quantizations are disabled while a pull runs', (tester) async {
    final controller = StreamController<PullProgress>();
    addTearDown(controller.close);
    final repository = FakeModelRepository(
      models: [testModel('llama3')],
      pullStream: (_) => controller.stream,
    );
    await pump(tester, repository: repository, catalog: catalogWithQwen());
    await tester.enterText(find.byKey(const Key('pull-name-field')), 'phi3');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);

    await tester.tap(find.byKey(const Key('browse-catalog-button')));
    await settle(tester);
    expect(find.textContaining('A pull is running'), findsOneWidget);
    await search(tester, 'qwen');
    await tester.tap(find.text('Qwen3-4B-GGUF'));
    await settle(tester);

    final tile = tester.widget<ListTile>(
      find.byKey(const ValueKey('quantization-Q4_K_M')),
    );
    expect(tile.enabled, isFalse);
  });

  testWidgets('a search with no matches says so', (tester) async {
    await pump(
      tester,
      repository: FakeModelRepository(models: [testModel('llama3')]),
      catalog: catalogWithQwen(),
    );
    await tester.tap(find.byKey(const Key('browse-catalog-button')));
    await settle(tester);

    await search(tester, 'zzz');

    expect(find.text('No matches'), findsOneWidget);
  });

  testWidgets('the pull card offers stop watching when the server cannot '
      'stop it', (tester) async {
    final controller = StreamController<PullProgress>();
    addTearDown(controller.close);
    await pump(
      tester,
      repository: FakeModelRepository(
        models: [testModel('qwen')],
        pullStream: (_) => controller.stream,
        capabilities: const ModelCapabilities(
          canPull: true,
          canDelete: false,
          canManageLoad: true,
          canCancelPull: false,
        ),
      ),
      catalog: catalogWithQwen(),
    );

    await tester.enterText(
      find.byKey(const Key('pull-name-field')),
      'ibm/granite-4-micro',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);

    expect(find.text('Pulling ibm/granite-4-micro'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
    expect(find.textContaining('Runs on the server'), findsOneWidget);

    // A stuck or paused job must never trap the single pull slot.
    await tester.tap(find.text('Stop watching'));
    await tester.pumpAndSettle();

    expect(find.text('Pulling ibm/granite-4-micro'), findsNothing);
  });
}
