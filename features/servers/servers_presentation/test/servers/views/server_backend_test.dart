import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:servers_presentation/servers_presentation.dart';

import '../../support/fake_server_repository.dart';

void main() {
  final urlField = find.byKey(const Key('server-url-field'));

  Future<FakeServerRepository> pumpServers(
    WidgetTester tester, {
    FakeServerRepository? repository,
  }) async {
    final fake = repository ?? FakeServerRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: ServersScreen(repository: fake, onActiveChanged: () {}),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    return fake;
  }

  Future<void> openAddDialog(WidgetTester tester) async {
    await tester.tap(find.text('Add server'));
    await tester.pumpAndSettle();
  }

  String urlText(WidgetTester tester) =>
      tester.widget<TextField>(urlField).controller!.text;

  group('backend selector', () {
    testWidgets('shows on add and switches the type', (tester) async {
      await pumpServers(tester);
      await openAddDialog(tester);

      expect(find.byKey(const Key('backend-selector')), findsOneWidget);
      expect(find.byKey(const Key('backend-readonly')), findsNothing);
      expect(find.text('Ollama'), findsWidgets);
      expect(find.text('LM Studio'), findsOneWidget);
    });

    testWidgets('is read-only on edit', (tester) async {
      final fake = FakeServerRepository();
      fake.servers[1] = testLmStudioLanServer();
      await pumpServers(tester, repository: fake);

      await tester.tap(find.byTooltip('Edit server').last);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('backend-selector')), findsNothing);
      expect(find.byKey(const Key('backend-readonly')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('backend-readonly')),
          matching: find.text('LM Studio'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('fills the new default URL when the field is empty', (
      tester,
    ) async {
      await pumpServers(tester);
      await openAddDialog(tester);

      await tester.tap(find.text('LM Studio'));
      await tester.pumpAndSettle();

      expect(urlText(tester), BackendType.lmStudio.defaultUrl);
    });

    testWidgets('is disabled while a connection test is running', (
      tester,
    ) async {
      final held = Completer<ConnectionTest>();
      final fake = await pumpServers(tester);
      fake.heldTest = held;
      await openAddDialog(tester);
      final selector = find.byKey(const Key('backend-selector'));
      SegmentedButton<BackendType> button() =>
          tester.widget<SegmentedButton<BackendType>>(selector);
      expect(button().onSelectionChanged, isNotNull);
      await tester.enterText(urlField, BackendType.ollama.defaultUrl);

      await tester.tap(find.byKey(const Key('server-test-button')));
      await tester.pump();

      expect(button().onSelectionChanged, isNull);
      await tester.tap(find.text('LM Studio'), warnIfMissed: false);
      await tester.pump();
      expect(button().selected, {BackendType.ollama});
      expect(urlText(tester), BackendType.ollama.defaultUrl);

      held.complete(
        ConnectionTest.success(latency: const Duration(seconds: 0)),
      );
      await tester.pumpAndSettle();

      expect(button().onSelectionChanged, isNotNull);
    });

    testWidgets('swaps the other backend default but keeps a typed URL', (
      tester,
    ) async {
      await pumpServers(tester);
      await openAddDialog(tester);
      await tester.enterText(urlField, BackendType.ollama.defaultUrl);

      await tester.tap(find.text('LM Studio'));
      await tester.pumpAndSettle();
      expect(urlText(tester), BackendType.lmStudio.defaultUrl);

      await tester.enterText(urlField, 'http://bigmac.local:1234');
      await tester.tap(find.text('Ollama').last);
      await tester.pumpAndSettle();
      expect(urlText(tester), 'http://bigmac.local:1234');
    });
  });

  group('add and edit', () {
    testWidgets('adds an LM Studio server, stripping a pasted /v1', (
      tester,
    ) async {
      final fake = await pumpServers(tester);
      await openAddDialog(tester);

      await tester.tap(find.text('LM Studio'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('server-name-field')),
        'Studio',
      );
      await tester.enterText(urlField, 'http://bigmac.local:1234/v1');
      await tester.tap(find.byKey(const Key('server-save-button')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(fake.servers.last.backendType, BackendType.lmStudio);
      expect(fake.servers.last.url, 'http://bigmac.local:1234');
      expect(fake.testedBackendTypes.last, BackendType.lmStudio);
    });

    testWidgets('the inline test passes the chosen type', (tester) async {
      final fake = await pumpServers(tester);
      fake.testedBackendTypes.clear();
      await openAddDialog(tester);

      await tester.tap(find.text('LM Studio'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('server-test-button')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(fake.testedBackendTypes, [BackendType.lmStudio]);
    });

    testWidgets('editing an LM Studio server keeps its type', (tester) async {
      final fake = FakeServerRepository();
      fake.servers[1] = testLmStudioLanServer();
      await pumpServers(tester, repository: fake);

      await tester.tap(find.byTooltip('Edit server').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('server-name-field')),
        'Renamed',
      );
      await tester.tap(find.byKey(const Key('server-save-button')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(fake.servers[1].name, 'Renamed');
      expect(fake.servers[1].backendType, BackendType.lmStudio);
    });
  });

  group('status line', () {
    testWidgets('shows the backend and latency when there is no version', (
      tester,
    ) async {
      final fake = FakeServerRepository();
      fake.servers[1] = testLmStudioLanServer();
      fake.testResultsByURL['http://192.168.1.10:11434'] =
          ConnectionTest.success(latency: const Duration(milliseconds: 12));

      await pumpServers(tester, repository: fake);

      expect(find.text('LM Studio · 12 ms'), findsOneWidget);
      expect(find.text('Ollama 0.40.11 · 12 ms'), findsOneWidget);
    });

    testWidgets('the dialog shows the same line after an inline test', (
      tester,
    ) async {
      final fake = FakeServerRepository();
      await pumpServers(tester, repository: fake);
      fake.testResultsByURL['http://studio:1234'] = ConnectionTest.success(
        latency: const Duration(milliseconds: 12),
      );
      await openAddDialog(tester);

      await tester.tap(find.text('LM Studio'));
      await tester.pumpAndSettle();
      await tester.enterText(urlField, 'http://studio:1234');
      await tester.tap(find.byKey(const Key('server-test-button')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text('LM Studio · 12 ms'), findsOneWidget);
    });
  });
}
