import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:patch/patch.dart';
import 'package:models_presentation/models_presentation.dart';

import '../../support/fake_model_repository.dart';

void main() {
  const ollama = ModelCapabilities(
    canPull: true,
    canDelete: true,
    canManageLoad: false,
  );
  const lmStudio = ModelCapabilities(
    canPull: false,
    canDelete: false,
    canManageLoad: true,
  );

  final unloaded = testModel('llama3')
      .copyWith(maxContextLength: const Value(8192));
  final loaded = testModel('qwen').copyWith(
    maxContextLength: const Value(262144),
    instances: const [
      ModelInstance(id: 'qwen', contextLength: 8192),
      ModelInstance(id: 'qwen:2', contextLength: 4096),
    ],
  );

  Future<FakeModelRepository> pumpModels(
    WidgetTester tester,
    ModelCapabilities capabilities,
  ) async {
    final repository = FakeModelRepository(
      models: [unloaded, loaded],
      capabilities: capabilities,
    );
    await tester.pumpWidget(
      MaterialApp(home: ModelsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('hides every load action when the backend cannot manage load', (
    tester,
  ) async {
    await pumpModels(tester, ollama);

    expect(find.text('Load'), findsNothing);
    expect(find.byTooltip('Unload'), findsNothing);
    expect(find.byTooltip('Change context length'), findsNothing);
    expect(find.textContaining('Loaded'), findsNothing);
  });

  testWidgets('shows load for an unloaded model and instance rows', (
    tester,
  ) async {
    await pumpModels(tester, lmStudio);

    expect(find.text('Load'), findsOneWidget);
    expect(find.text('Loaded · 8,192 of 262,144'), findsOneWidget);
    expect(find.text('Loaded · 4,096 of 262,144'), findsOneWidget);
    expect(find.text('qwen:2'), findsOneWidget);
    expect(find.byTooltip('Unload'), findsNWidgets(2));
    expect(find.byTooltip('Change context length'), findsNWidgets(2));
  });

  testWidgets('load asks for a length and loads the model', (tester) async {
    final repository = await pumpModels(tester, lmStudio);

    await tester.tap(find.text('Load'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('context-length-field')),
      '2048',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Load'));
    await tester.pumpAndSettle();

    expect(repository.loadedModels.single, (
      name: 'llama3',
      contextLength: 2048,
    ));
  });

  testWidgets('unload dispatches for the tapped instance', (tester) async {
    final repository = await pumpModels(tester, lmStudio);

    await tester.tap(find.byTooltip('Unload').last);
    await tester.pumpAndSettle();

    expect(repository.unloadedInstances, ['qwen:2']);
  });

  testWidgets('change context unloads then loads at the new length', (
    tester,
  ) async {
    final repository = await pumpModels(tester, lmStudio);

    await tester.tap(find.byTooltip('Change context length').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('context-length-field')),
      '16384',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Reload'));
    await tester.pumpAndSettle();

    expect(repository.unloadedInstances, ['qwen']);
    expect(repository.loadedModels.single, (
      name: 'qwen',
      contextLength: 16384,
    ));
  });
}
