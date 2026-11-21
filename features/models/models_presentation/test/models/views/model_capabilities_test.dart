import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:models_presentation/models_presentation.dart';

import '../../support/fake_model_repository.dart';

void main() {
  Future<void> pumpModels(
    WidgetTester tester, {
    required ModelCapabilities capabilities,
    List<OllamaModel>? models,
  }) async {
    final repository = FakeModelRepository(
      models: models ?? [testModel('llama3')],
      capabilities: capabilities,
    );
    await tester.pumpWidget(
      MaterialApp(home: ModelsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();
  }

  const listOnly = ModelCapabilities(
    canPull: false,
    canDelete: false,
    canManageLoad: false,
  );

  testWidgets('hides the pull bar and delete when unsupported', (tester) async {
    await pumpModels(tester, capabilities: listOnly);

    expect(find.byKey(const Key('pull-name-field')), findsNothing);
    expect(find.byTooltip('Delete model'), findsNothing);
    expect(find.text('Llama 8B'), findsOneWidget);
  });

  testWidgets('shows the pull bar and delete when supported', (tester) async {
    await pumpModels(
      tester,
      capabilities: const ModelCapabilities(
        canPull: true,
        canDelete: true,
        canManageLoad: false,
      ),
    );

    expect(find.byKey(const Key('pull-name-field')), findsOneWidget);
    expect(find.byTooltip('Delete model'), findsOneWidget);
  });

  testWidgets('gates pull and delete independently', (tester) async {
    await pumpModels(
      tester,
      capabilities: const ModelCapabilities(
        canPull: false,
        canDelete: true,
        canManageLoad: false,
      ),
    );

    expect(find.byKey(const Key('pull-name-field')), findsNothing);
    expect(find.byTooltip('Delete model'), findsOneWidget);
  });

  testWidgets('empty copy does not point at the pull bar when it is hidden', (
    tester,
  ) async {
    await pumpModels(tester, capabilities: listOnly, models: const []);

    expect(find.textContaining('Pull a model by name above'), findsNothing);
    expect(
      find.textContaining('Add a model on the server itself'),
      findsOneWidget,
    );
  });

  testWidgets('empty copy mentions the pull bar when it is shown', (
    tester,
  ) async {
    await pumpModels(
      tester,
      capabilities: const ModelCapabilities(
        canPull: true,
        canDelete: true,
        canManageLoad: false,
      ),
      models: const [],
    );

    expect(find.textContaining('Pull a model by name above'), findsOneWidget);
  });
}
