import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:servers_presentation/servers_presentation.dart';

import '../../support/fake_server_repository.dart';

void main() {
  Future<void> pumpDialog(
    WidgetTester tester,
    FakeServerRepository repository,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showSystemPromptSettingsDialog(
                context,
                repository: repository,
                serverId: 'local',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  FilledButton saveButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'));

  FakeServerRepository repositoryWithPrompt(String? prompt) {
    final repository = FakeServerRepository();
    repository.serversList[0] = repository.serversList[0].copyWith(
      prompts: SystemPromptConfiguration(globalPrompt: prompt),
    );
    return repository;
  }

  testWidgets('loads and shows the saved prompt', (tester) async {
    await pumpDialog(tester, repositoryWithPrompt('Be brief.'));

    expect(find.text('Be brief.'), findsOneWidget);
    expect(
      find.textContaining('while it is the active server'),
      findsOneWidget,
    );
    expect(find.text('9 / 4096'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);
  });

  testWidgets('stays editable when the server cannot list its models', (
    tester,
  ) async {
    final repository = repositoryWithPrompt('Be brief.')
      ..modelNamesError = Exception('unreachable');
    await pumpDialog(tester, repository);

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Be brief.'), findsOneWidget);
  });

  testWidgets('enables Save on change, persists it and closes', (tester) async {
    final repository = repositoryWithPrompt('Be brief.');
    await pumpDialog(tester, repository);

    await tester.enterText(find.byType(TextField), '  Be formal.  ');
    await tester.pump();
    expect(saveButton(tester).onPressed, isNotNull);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.servers.first.prompts.globalPrompt, equals('Be formal.'));
    expect(find.byType(SystemPromptSettingsDialog), findsNothing);
  });

  testWidgets('blank text clears the saved prompt', (tester) async {
    final repository = repositoryWithPrompt('Be brief.');
    await pumpDialog(tester, repository);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.servers.first.prompts.globalPrompt, isNull);
  });

  testWidgets('keeps the cursor where the user typed', (tester) async {
    await pumpDialog(tester, repositoryWithPrompt('Hello world'));

    final field = find.byType(TextField);
    await tester.enterText(field, 'Hello brave world');
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'Hello brave world',
        selection: TextSelection.collapsed(offset: 5),
      ),
    );
    await tester.pump();

    final controller = tester.widget<TextField>(field).controller!;
    expect(controller.selection.baseOffset, equals(5));
  });

  testWidgets('Close dismisses the dialog without saving', (tester) async {
    final repository = repositoryWithPrompt('Be brief.');
    await pumpDialog(tester, repository);

    await tester.enterText(find.byType(TextField), 'Changed');
    await tester.pump();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    expect(find.byType(SystemPromptSettingsDialog), findsNothing);
    expect(repository.servers.first.prompts.globalPrompt, equals('Be brief.'));
  });

  testWidgets('shows the error and a Close action when loading fails', (
    tester,
  ) async {
    final repository = FakeServerRepository()..listError = Exception('boom');
    await pumpDialog(tester, repository);

    expect(
      find.textContaining('Failed to load system prompt settings'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Close'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);
  });
}
