import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:models_presentation/models_presentation.dart';

import '../../support/fake_exceptions.dart';
import '../../support/fake_model_repository.dart';

void main() {
  final unloaded = testModel('llama3');
  final loaded = testModel('qwen', family: 'qwen').copyWith(
    instances: const [ModelInstance(id: 'qwen', contextLength: 8192)],
  );

  Future<FakeModelRepository> pumpModels(
    WidgetTester tester, {
    List<Model>? models,
  }) async {
    final repository = FakeModelRepository(models: models ?? [unloaded, loaded]);
    await tester.pumpWidget(
      MaterialApp(home: ModelsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('shows delete only for downloaded, unloaded models', (
    tester,
  ) async {
    await pumpModels(tester);

    expect(find.byTooltip('Delete'), findsOneWidget);
    expect(find.text('Load'), findsOneWidget);
  });

  testWidgets('shows no delete when every model is loaded', (tester) async {
    await pumpModels(tester, models: [loaded]);

    expect(find.byTooltip('Delete'), findsNothing);
  });

  testWidgets('cancel leaves the model and makes no delete call', (
    tester,
  ) async {
    final repository = await pumpModels(tester);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete model?'), findsOneWidget);
    expect(find.textContaining('"llama3"'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repository.deletedModels, isEmpty);
    expect(repository.calls, ['list']);
    expect(find.text('Llama 8B'), findsOneWidget);
  });

  testWidgets('confirming deletes and removes the model without a refresh', (
    tester,
  ) async {
    final repository = await pumpModels(tester);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(repository.deletedModels, ['llama3']);
    expect(find.text('Llama 8B'), findsNothing);
    expect(find.text('Qwen 8B'), findsOneWidget);
    expect(find.textContaining('Could not reach'), findsNothing);
  });

  testWidgets('a failed delete keeps the model and shows an error', (
    tester,
  ) async {
    final repository = await pumpModels(tester)
      ..deleteError = const FakeApiException(
        'model is loaded',
        statusCode: 400,
      );

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(repository.deletedModels, isEmpty);
    expect(find.text('Llama 8B'), findsOneWidget);
    expect(find.text('model is loaded'), findsOneWidget);
  });

  testWidgets('a deleted model stays absent after a refresh', (tester) async {
    final repository = await pumpModels(tester);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Llama 8B'), findsNothing);

    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();

    expect(find.text('Llama 8B'), findsNothing);
    expect(find.text('Qwen 8B'), findsOneWidget);
    expect(repository.deletedModels, ['llama3']);
  });
}
