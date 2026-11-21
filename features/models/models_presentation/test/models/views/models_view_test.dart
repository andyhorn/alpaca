import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:models_presentation/models_presentation.dart';
import 'package:ollama_client/ollama_client.dart';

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
          const OllamaModel(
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

  testWidgets(
    'pull shows progress with percent, then cancel restores the bar',
    (tester) async {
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

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Pulling phi3'), findsNothing);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('pull-name-field')))
            .enabled,
        isTrue,
      );
      expect(fake.pulledModels, ['phi3']);
    },
  );

  testWidgets('reloads the list after a successful pull', (tester) async {
    final fake = FakeModelRepository(models: [testModel('llama3')]);
    await pumpModels(tester, repository: fake);

    await tester.enterText(find.byKey(const Key('pull-name-field')), 'phi3');
    await tester.tap(find.text('Pull'));
    await tester.pumpAndSettle();

    expect(fake.listCallCount, 2);
    expect(find.text('Pulling phi3'), findsNothing);
  });

  testWidgets('delete asks for confirmation and removes the card', (
    tester,
  ) async {
    final fake = await pumpModels(tester);

    await tester.tap(find.byTooltip('Delete model').first);
    await tester.pumpAndSettle();

    expect(find.text('Delete model?'), findsOneWidget);
    expect(find.textContaining('"llama3"'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(fake.deletedModels, ['llama3']);
    expect(find.text('Llama 8B'), findsNothing);
    expect(find.text('Mistral 7B'), findsOneWidget);
  });

  testWidgets('cancelling the delete dialog deletes nothing', (tester) async {
    final fake = await pumpModels(tester);

    await tester.tap(find.byTooltip('Delete model').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(fake.deletedModels, isEmpty);
    expect(find.text('Llama 8B'), findsOneWidget);
  });

  testWidgets('shows an error state with retry', (tester) async {
    final fake = FakeModelRepository()
      ..listError = const OllamaNetworkException('refused');
    await tester.pumpWidget(MaterialApp(home: ModelsScreen(repository: fake)));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Could not reach the Ollama server'),
      findsOneWidget,
    );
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
