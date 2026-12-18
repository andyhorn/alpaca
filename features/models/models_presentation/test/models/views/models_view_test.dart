import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:models_presentation/models_presentation.dart';

import '../../support/fake_catalog_repository.dart';
import '../../support/fake_exceptions.dart';
import '../../support/fake_model_repository.dart';

void main() {
  Future<FakeModelRepository> pumpModels(
    WidgetTester tester, {
    FakeModelRepository? repository,
  }) async {
    final fake =
        repository ??
        FakeModelRepository(
          models: [
            testModel('llama3'),
            testModel(
              'mistral',
              family: 'mistral',
              parameterSize: '7B',
              size: 700 * 1024 * 1024,
            ),
          ],
        );
    await tester.pumpWidget(MaterialApp(home: ModelsScreen(repository: fake)));
    await tester.pumpAndSettle();
    return fake;
  }

  testWidgets('leaves out the updated date when a model has none', (
    tester,
  ) async {
    await pumpModels(
      tester,
      repository: FakeModelRepository(
        models: [
          const Model(
            name: 'qwen',
            model: 'qwen',
            size: 4 * 1024 * 1024 * 1024,
          ),
        ],
      ),
    );

    expect(find.text('4.0 GB'), findsOneWidget);
    expect(find.textContaining('updated'), findsNothing);
  });

  testWidgets('the empty state points to Hugging Face with a catalog', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ModelsScreen(
          repository: FakeModelRepository(models: []),
          catalogRepository: FakeCatalogRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Pull a model by name above, or browse Hugging Face '
        'with the button in the top bar.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the empty state points to the Servers screen without one', (
    tester,
  ) async {
    await pumpModels(tester, repository: FakeModelRepository(models: []));

    expect(
      find.text(
        'Pull a model by name above, or check the server address on '
        'the Servers screen.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('draws the search field unfilled with the outline stroke', (
    tester,
  ) async {
    await pumpModels(tester);

    final decoration = tester
        .widget<TextField>(find.widgetWithText(TextField, 'Search models'))
        .decoration!;
    final enabled = decoration.enabledBorder! as OutlineInputBorder;
    final focused = decoration.focusedBorder! as OutlineInputBorder;
    final scheme = Theme.of(tester.element(find.byType(ModelsScreen)))
        .colorScheme;

    expect(decoration.filled, isFalse);
    expect(enabled.borderSide.color, scheme.outline);
    expect(focused.borderSide.color, scheme.primary);
  });

  testWidgets('lists models with their details', (tester) async {
    await pumpModels(tester);

    // Title should be readable format (family + parameterSize)
    expect(find.text('Llama 8B'), findsOneWidget);
    expect(find.text('Mistral 7B'), findsOneWidget);
    // Subtitle with model ID + quantization
    expect(find.text('llama3 · UD-Q4_K_M'), findsOneWidget);
    expect(find.text('mistral · UD-Q4_K_M'), findsOneWidget);
    // Details line
    expect(find.text('llama · 8B · Q4_K_M'), findsOneWidget);
    expect(find.text('mistral · 7B · Q4_K_M'), findsOneWidget);
    expect(find.textContaining('4.0 GB · updated'), findsOneWidget);
    expect(find.textContaining('700.0 MB · updated'), findsOneWidget);
    expect(find.text('No models on this server'), findsNothing);
  });

  testWidgets('shows the empty state when the server has no models', (
    tester,
  ) async {
    await pumpModels(tester, repository: FakeModelRepository());

    expect(find.text('No models on this server'), findsOneWidget);
    expect(find.byKey(const Key('model-search-field')), findsNothing);
  });

  testWidgets('search filters the list live', (tester) async {
    await pumpModels(tester);

    await tester.enterText(
      find.byKey(const Key('model-search-field')),
      'llama',
    );
    await tester.pumpAndSettle();

    expect(find.text('Llama 8B'), findsOneWidget);
    expect(find.text('Mistral 7B'), findsNothing);
  });

  testWidgets('shows a no-matches state', (tester) async {
    await pumpModels(tester);

    await tester.enterText(find.byKey(const Key('model-search-field')), 'gpt');
    await tester.pumpAndSettle();

    expect(find.text('No matches'), findsOneWidget);
    expect(find.textContaining('"gpt"'), findsOneWidget);
  });

  testWidgets('pull shows progress with percent and no stop control', (
    tester,
  ) async {
    final controller = StreamController<PullProgress>();
    addTearDown(controller.close);
    final fake = FakeModelRepository(
      models: [testModel('llama3')],
      pullStream: (_) => controller.stream,
    );
    await pumpModels(tester, repository: fake);

    await tester.enterText(find.byKey(const Key('pull-name-field')), 'phi3');
    await tester.tap(find.text('Pull'));
    await tester.pump();

    expect(find.text('Pulling phi3'), findsOneWidget);
    // The pull bar is disabled while a pull is active (D-3).
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('pull-name-field')))
          .enabled,
      isFalse,
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    controller.add(
      const PullProgress(status: 'downloading', total: 1000, completed: 500),
    );
    await tester.pumpAndSettle();

    expect(find.text('50%'), findsOneWidget);
    expect(find.textContaining('downloading'), findsOneWidget);

    // A counter-less step must not blink the percent back to indeterminate.
    controller.add(const PullProgress(status: 'verifying sha256 digest'));
    await tester.pumpAndSettle();

    expect(find.text('50%'), findsOneWidget);
    expect(find.textContaining('verifying sha256 digest'), findsOneWidget);

    expect(find.text('Stop watching'), findsNothing);
    expect(find.textContaining('Runs on the server'), findsNothing);
    expect(fake.pulledModels, ['phi3']);
  });

  testWidgets('the pull progress card sits below the search field', (
    tester,
  ) async {
    final controller = StreamController<PullProgress>();
    addTearDown(controller.close);
    final fake = FakeModelRepository(
      models: [testModel('llama3')],
      pullStream: (_) => controller.stream,
    );
    await pumpModels(tester, repository: fake);

    await tester.enterText(find.byKey(const Key('pull-name-field')), 'phi3');
    await tester.tap(find.text('Pull'));
    await tester.pump();

    final searchBottom = tester
        .getBottomLeft(find.byKey(const Key('model-search-field')))
        .dy;
    final cardTop = tester.getTopLeft(find.byType(PullProgressView)).dy;
    final cardBottom = tester.getBottomLeft(find.byType(PullProgressView)).dy;
    final firstModelTop = tester.getTopLeft(find.byType(ModelCard)).dy;
    expect(cardTop, greaterThanOrEqualTo(searchBottom));
    expect(cardBottom, lessThanOrEqualTo(firstModelTop));
  });

  testWidgets('with no models the pull progress card sits below the pull bar', (
    tester,
  ) async {
    final controller = StreamController<PullProgress>();
    addTearDown(controller.close);
    final fake = FakeModelRepository(
      models: const [],
      pullStream: (_) => controller.stream,
    );
    await pumpModels(tester, repository: fake);

    await tester.enterText(find.byKey(const Key('pull-name-field')), 'phi3');
    await tester.tap(find.text('Pull'));
    await tester.pump();

    expect(find.byKey(const Key('model-search-field')), findsNothing);
    final pullBarBottom = tester.getBottomLeft(find.byType(ModelPullBar)).dy;
    final cardTop = tester.getTopLeft(find.byType(PullProgressView)).dy;
    expect(cardTop, greaterThanOrEqualTo(pullBarBottom));
  });

  testWidgets('leaving the screen stops watching the pull', (tester) async {
    final controller = StreamController<PullProgress>();
    addTearDown(controller.close);
    final fake = FakeModelRepository(
      models: [testModel('llama3')],
      pullStream: (_) => controller.stream,
    );
    await pumpModels(tester, repository: fake);

    await tester.enterText(find.byKey(const Key('pull-name-field')), 'phi3');
    await tester.tap(find.text('Pull'));
    await tester.pump();
    expect(controller.hasListener, isTrue);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpAndSettle();

    expect(controller.hasListener, isFalse);
  });

  testWidgets('reloads the list after a successful pull', (tester) async {
    final fake = FakeModelRepository(models: [testModel('llama3')]);
    await pumpModels(tester, repository: fake);

    await tester.enterText(find.byKey(const Key('pull-name-field')), 'phi3');
    await tester.tap(find.text('Pull'));
    await tester.pumpAndSettle();

    expect(fake.listCallCount, 2);
    expect(find.text('Pulling phi3'), findsNothing);
  });

  testWidgets('shows an error state with retry', (tester) async {
    final fake = FakeModelRepository()
      ..listError = const FakeNetworkException('refused');
    await tester.pumpWidget(MaterialApp(home: ModelsScreen(repository: fake)));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not reach the server'), findsOneWidget);
    expect(find.text('No models on this server'), findsOneWidget);

    fake
      ..listError = null
      ..models = [testModel('llama3')];
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Llama 8B'), findsOneWidget);
    expect(find.textContaining('Could not reach'), findsNothing);
  });
}
