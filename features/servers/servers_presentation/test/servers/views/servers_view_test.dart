import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:servers_presentation/servers_presentation.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/fake_server_repository.dart';

bool retestItemEnabled(WidgetTester tester) {
  final item = find.ancestor(
    of: find.text('Retest connection'),
    matching: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
  );
  return (tester.widget(item) as PopupMenuItem).enabled;
}

void main() {
  /// Pumps the screen and settles past the initial load + status sweep,
  /// where per-row spinners would otherwise keep the scheduler busy.
  Future<FakeServerRepository> pumpServers(
    WidgetTester tester, {
    FakeServerRepository? repository,
    VoidCallback? onActiveChanged,
  }) async {
    final fake = repository ?? FakeServerRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: ServersScreen(
          repository: fake,
          onActiveChanged: onActiveChanged ?? () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    return fake;
  }

  testWidgets('lists profiles with the active marker and status lines', (
    tester,
  ) async {
    await pumpServers(tester);

    expect(find.text('Local'), findsOneWidget);
    expect(find.text('LAN box'), findsOneWidget);
    expect(find.text('http://localhost:11434'), findsOneWidget);
    expect(find.text('http://192.168.1.10:11434'), findsOneWidget);
    // The active profile gets the chip; the other gets the activate bolt.
    expect(find.text('Active'), findsOneWidget);
    expect(find.byIcon(Icons.bolt_outlined), findsOneWidget);
    // Both rows finished their connection test.
    expect(find.text('Connected · 12 ms'), findsNWidgets(2));
    expect(find.text('Add server'), findsOneWidget);
  });

  testWidgets('shows the client message for an unreachable server', (
    tester,
  ) async {
    final fake = FakeServerRepository();
    fake.testResultsByURL['http://192.168.1.10:11434'] = ConnectionTest.failure(
      'Failed to reach LM Studio server at http://192.168.1.10:11434',
    );
    await pumpServers(tester, repository: fake);

    expect(
      find.text(
        'Failed to reach LM Studio server at http://192.168.1.10:11434',
      ),
      findsOneWidget,
    );
    expect(find.text('Connected · 12 ms'), findsOneWidget);
  });

  testWidgets('retests a single row on demand', (tester) async {
    final fake = await pumpServers(tester);
    fake.testedUrls.clear();

    await tester.tap(find.byTooltip('More actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retest connection'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(fake.testedUrls, ['http://localhost:11434']);
  });

  testWidgets('adds a server through the dialog, with an inline test', (
    tester,
  ) async {
    final fake = await pumpServers(tester);

    await tester.tap(find.text('Add server'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('server-name-field')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('server-name-field')),
      'Backup box',
    );
    await tester.enterText(
      find.byKey(const Key('server-url-field')),
      'http://10.0.0.9:11434',
    );

    // Inline test (S7) before saving.
    await tester.tap(find.byKey(const Key('server-test-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Connected · 12 ms'), findsNWidgets(3));

    await tester.tap(find.byKey(const Key('server-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Backup box'), findsOneWidget);
    expect(fake.servers, hasLength(3));
    expect(fake.servers.last.name, 'Backup box');
    expect(fake.servers.last.url, 'http://10.0.0.9:11434');
  });

  testWidgets('rejects a malformed URL without saving', (tester) async {
    final fake = await pumpServers(tester);

    await tester.tap(find.text('Add server'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('server-name-field')), 'Bad');
    await tester.enterText(
      find.byKey(const Key('server-url-field')),
      'not a url',
    );
    await tester.tap(find.byKey(const Key('server-save-button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a host name or address, e.g. bigmac.local'),
      findsOneWidget,
    );
    // The dialog is still open and nothing was saved.
    expect(find.byKey(const Key('server-name-field')), findsOneWidget);
    expect(fake.servers, hasLength(2));
  });

  testWidgets('deletes a server through the confirmation dialog', (
    tester,
  ) async {
    final fake = await pumpServers(tester);

    await tester.tap(find.byTooltip('More actions').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete server'));
    await tester.pumpAndSettle();

    expect(find.text('Delete server?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('LAN box'), findsOneWidget);

    await tester.tap(find.byTooltip('More actions').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete server'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('LAN box'), findsNothing);
    expect(fake.deletedIds, ['lan']);
  });

  testWidgets('activates a server and fires onActiveChanged', (tester) async {
    var changed = 0;
    await pumpServers(tester, onActiveChanged: () => changed++);

    expect(changed, 0);
    await tester.tap(find.byIcon(Icons.bolt_outlined));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(changed, 1);
    // The Active marker moved from the Local card to the LAN card.
    final lanCard = find.ancestor(
      of: find.text('LAN box'),
      matching: find.byType(Card),
    );
    final localCard = find.ancestor(
      of: find.text('Local'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: lanCard, matching: find.text('Active')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: lanCard, matching: find.byIcon(Icons.check_circle)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: localCard, matching: find.text('Active')),
      findsNothing,
    );
  });

  testWidgets('styles the dialog Test button as the secondary button', (
    tester,
  ) async {
    await pumpServers(tester);

    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();

    final finder = find.byKey(const Key('server-test-button'));
    final style = tester.widget<FilledButton>(finder).style!;
    final scheme = Theme.of(tester.element(finder)).colorScheme;

    expect(style.backgroundColor?.resolve({}), scheme.secondaryContainer);
    expect(style.foregroundColor?.resolve({}), scheme.onSecondaryContainer);
  });

  testWidgets('adds a server, stripping a pasted /v1', (tester) async {
    final fake = await pumpServers(tester);
    await tester.tap(find.text('Add server'));
    await tester.pumpAndSettle();
    final urlField = find.byKey(const Key('server-url-field'));
    await tester.enterText(
      find.byKey(const Key('server-name-field')),
      'Studio',
    );
    await tester.enterText(urlField, 'http://host:1234/v1');

    await tester.tap(find.byKey(const Key('server-test-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(urlField).controller!.text,
      'http://host:1234',
    );
    expect(fake.testedUrls.last, 'http://host:1234');

    await tester.enterText(urlField, 'http://host:1234/v1');
    await tester.tap(find.byKey(const Key('server-save-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(fake.servers.last.url, 'http://host:1234');
  });

  testWidgets('saves a bare host as an http URL with the default port', (
    tester,
  ) async {
    final fake = await pumpServers(tester);
    await tester.tap(find.text('Add server'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('server-name-field')),
      'Studio',
    );
    await tester.enterText(
      find.byKey(const Key('server-url-field')),
      'bigmac.local',
    );

    await tester.tap(find.byKey(const Key('server-save-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(fake.servers.last.url, 'http://bigmac.local:1234');
  });

  testWidgets('the Test button uses the normalized URL', (tester) async {
    final fake = await pumpServers(tester);
    await tester.tap(find.text('Add server'));
    await tester.pumpAndSettle();
    final urlField = find.byKey(const Key('server-url-field'));
    await tester.enterText(urlField, '  192.168.1.20  ');

    await tester.tap(find.byKey(const Key('server-test-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(fake.testedUrls.last, 'http://192.168.1.20:1234');
    expect(
      tester.widget<TextField>(urlField).controller!.text,
      'http://192.168.1.20:1234',
    );
  });

  testWidgets('a URL edit of the active server fires onActiveChanged even '
      'when the token save fails', (tester) async {
    var changed = 0;
    final fake = FakeServerRepository()
      ..saveTokenError = const TokenStorageException();
    await pumpServers(
      tester,
      repository: fake,
      onActiveChanged: () => changed++,
    );
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('server-url-field')),
      'http://10.0.0.7:1234',
    );
    await tester.enterText(find.byKey(const Key('server-token-field')), 'new');
    await tester.tap(find.byKey(const Key('server-save-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(changed, 1);
    expect(find.text('http://10.0.0.7:1234'), findsOneWidget);
  });

  testWidgets('shows the bare-host hint in the URL field', (tester) async {
    await pumpServers(tester);
    await tester.tap(find.text('Add server'));
    await tester.pumpAndSettle();

    expect(find.text('bigmac.local or 192.168.1.20'), findsOneWidget);
  });

  testWidgets('the first added server is active and fires one change', (
    tester,
  ) async {
    var changed = 0;
    final fake = FakeServerRepository(servers: [])..activeId = null;
    await pumpServers(
      tester,
      repository: fake,
      onActiveChanged: () => changed++,
    );
    expect(changed, 0);
    expect(find.text('Active'), findsNothing);

    await tester.tap(find.text('Add server'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('server-name-field')),
      'Studio',
    );
    await tester.enterText(
      find.byKey(const Key('server-url-field')),
      'bigmac.local',
    );
    await tester.tap(find.byKey(const Key('server-save-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(changed, 1);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Studio'), findsOneWidget);
  });

  testWidgets('deleting the last server fires onActiveChanged', (tester) async {
    var changed = 0;
    final fake = FakeServerRepository(
      servers: [
        ServerProfile(
          id: 'only',
          name: 'Only',
          url: 'http://only:1234',
          addedAt: DateTime.utc(2026, 11, 5),
        ),
      ],
    )..activeId = 'only';
    await pumpServers(
      tester,
      repository: fake,
      onActiveChanged: () => changed++,
    );
    expect(changed, 0);

    await tester.tap(find.byTooltip('More actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete server'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(changed, 1);
    expect(find.text('No servers yet'), findsOneWidget);
  });

  testWidgets('edits a server in place through the dialog', (tester) async {
    final fake = await pumpServers(tester);

    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();

    // Prefilled from the first (Local) profile.
    expect(find.text('Edit server'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('server-name-field')))
          .controller!
          .text,
      'Local',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('server-url-field')))
          .controller!
          .text,
      'http://localhost:11434',
    );

    // Inline test before saving (S7).
    await tester.tap(find.byKey(const Key('server-test-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Connected · 12 ms'), findsNWidgets(3));

    await tester.enterText(
      find.byKey(const Key('server-name-field')),
      'Local M4',
    );
    await tester.tap(find.byKey(const Key('server-save-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // Updated in place: same profile, new name, list unchanged.
    expect(find.text('Local M4'), findsOneWidget);
    expect(find.text('Local'), findsNothing);
    expect(fake.servers, hasLength(2));
    expect(fake.servers.first.id, 'local');
    expect(fake.servers.first.name, 'Local M4');
  });

  group('API token field', () {
    const tokenField = Key('server-token-field');

    Future<void> openEdit(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();
    }

    Future<void> saveDialog(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('server-save-button')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    testWidgets('is obscured and the toggle reveals it', (tester) async {
      await pumpServers(tester);
      await tester.tap(find.text('Add server'));
      await tester.pumpAndSettle();

      expect(find.text('API token (optional)'), findsOneWidget);
      EditableText field() => tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(tokenField),
          matching: find.byType(EditableText),
        ),
      );
      expect(field().obscureText, isTrue);

      await tester.tap(find.byKey(const Key('server-token-toggle')));
      await tester.pump();

      expect(field().obscureText, isFalse);
    });

    testWidgets('add: the typed token is tested and then stored', (
      tester,
    ) async {
      final fake = await pumpServers(tester);
      await tester.tap(find.text('Add server'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('server-name-field')), 'B');
      await tester.enterText(
        find.byKey(const Key('server-url-field')),
        'http://10.0.0.9:1234',
      );
      await tester.enterText(find.byKey(tokenField), 'secret');

      await tester.tap(find.byKey(const Key('server-test-button')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(fake.testedTokens.last, 'secret');

      await saveDialog(tester);

      expect(fake.tokens['new-3'], 'secret');
    });

    testWidgets('edit: pre-fills the saved token and keeps it untouched', (
      tester,
    ) async {
      final fake = FakeServerRepository()..tokens['local'] = 'saved';
      await pumpServers(tester, repository: fake);
      await openEdit(tester);

      expect(
        tester.widget<TextField>(find.byKey(tokenField)).controller!.text,
        'saved',
      );

      await tester.enterText(
        find.byKey(const Key('server-name-field')),
        'Renamed',
      );
      await saveDialog(tester);

      expect(fake.tokens['local'], 'saved');
    });

    testWidgets('edit: a failed pre-fill never wipes the saved token', (
      tester,
    ) async {
      final fake = FakeServerRepository()
        ..tokens['local'] = 'saved'
        ..tokenReadsFail = true;
      await pumpServers(tester, repository: fake);
      await openEdit(tester);
      expect(
        tester.widget<TextField>(find.byKey(tokenField)).controller!.text,
        isEmpty,
      );
      await tester.enterText(
        find.byKey(const Key('server-name-field')),
        'Renamed',
      );

      await saveDialog(tester);

      expect(fake.tokens['local'], 'saved');
    });

    testWidgets('edit: a failed pre-fill still tests with the saved token', (
      tester,
    ) async {
      final fake = FakeServerRepository()..tokens['local'] = 'saved';
      await pumpServers(tester, repository: fake);
      fake.failingTokenReads = 1;
      await openEdit(tester);
      expect(
        tester.widget<TextField>(find.byKey(tokenField)).controller!.text,
        isEmpty,
      );

      await tester.tap(find.byKey(const Key('server-test-button')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(fake.testedTokens.last, 'saved');
    });

    testWidgets('edit: clearing the field removes the token', (tester) async {
      final fake = FakeServerRepository()..tokens['local'] = 'saved';
      await pumpServers(tester, repository: fake);
      await openEdit(tester);

      await tester.enterText(find.byKey(tokenField), '');
      await saveDialog(tester);

      expect(fake.tokens.containsKey('local'), isFalse);
    });

    testWidgets('edit: typing a new token replaces it', (tester) async {
      final fake = FakeServerRepository()..tokens['local'] = 'saved';
      await pumpServers(tester, repository: fake);
      await openEdit(tester);

      await tester.enterText(find.byKey(tokenField), 'fresh');
      await saveDialog(tester);

      expect(fake.tokens['local'], 'fresh');
    });
  });

  testWidgets('rejects an empty name without saving', (tester) async {
    final fake = await pumpServers(tester);

    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('server-name-field')), '   ');
    await tester.tap(find.byKey(const Key('server-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a name'), findsOneWidget);
    expect(fake.servers.first.name, 'Local');
  });

  testWidgets('editing the active profile URL requests a dependency reload', (
    tester,
  ) async {
    var changed = 0;
    await pumpServers(tester, onActiveChanged: () => changed++);
    expect(changed, 0);

    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('server-url-field')),
      'http://127.0.0.1:11434',
    );
    await tester.tap(find.byKey(const Key('server-save-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(changed, 1);
  });

  testWidgets('shows the checking state while a retest is in flight', (
    tester,
  ) async {
    final fake = await pumpServers(tester);
    final held = Completer<ConnectionTest>();
    fake.heldTest = held;

    await tester.tap(find.byTooltip('More actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retest connection'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Testing…'), findsOneWidget);
    // The retest item is disabled on the row being tested; the other row's
    // stays enabled.
    await tester.tap(find.byTooltip('More actions').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(retestItemEnabled(tester), isFalse);
    await tester.tapAt(const Offset(1, 1));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('More actions').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(retestItemEnabled(tester), isTrue);
    await tester.tapAt(const Offset(1, 1));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    held.complete(
      ConnectionTest.success(latency: const Duration(milliseconds: 40)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connected · 40 ms'), findsOneWidget);
    expect(find.text('Testing…'), findsNothing);
  });

  testWidgets('shows the error banner and Retry re-dispatches the load', (
    tester,
  ) async {
    final fake = FakeServerRepository();
    fake.listError = StateError('prefs unavailable');

    await tester.pumpWidget(
      MaterialApp(
        home: ServersScreen(repository: fake, onActiveChanged: () {}),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.textContaining('prefs unavailable'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    fake.listError = null;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Local'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  group('ServerCard', () {
    Future<void> pumpCard(
      WidgetTester tester, {
      ThemeData? theme,
      ConnectionStatus status = ConnectionStatus.checking,
      bool isDeleting = false,
    }) {
      return tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: ServerCard(
              server: ServerProfile(
                id: 'a',
                name: 'Box',
                url: 'http://box:11434',
                addedAt: DateTime.utc(2026, 11, 5),
              ),
              status: status,
              isActive: false,
              isDeleting: isDeleting,
              onActivate: () {},
              onTest: () {},
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      );
    }

    testWidgets('colours name, url and actions per the design', (tester) async {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        await pumpCard(tester, theme: theme);
        await tester.pump(const Duration(seconds: 1));
        final brightness = theme.brightness;

        expect(
          tester.widget<Text>(find.text('Box')).style?.color,
          AppColors.getTextPrimaryColor(brightness),
        );
        expect(
          tester.widget<Text>(find.text('http://box:11434')).style?.color,
          AppColors.getTextTertiaryColor(brightness),
        );
        final edit = tester.widget<IconButton>(
          find.widgetWithIcon(IconButton, Icons.edit_outlined),
        );
        expect(edit.color, AppColors.getTextSecondaryColor(brightness));
      }
    });

    testWidgets('colours the status line per the design', (tester) async {
      final reachable = ConnectionStatus.of(
        ConnectionTest.success(latency: const Duration(milliseconds: 42)),
      );
      final failed = ConnectionStatus.of(ConnectionTest.failure('Boom'));
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        await pumpCard(tester, theme: theme, status: reachable);
        await tester.pump(const Duration(seconds: 1));
        expect(
          tester.widget<Text>(find.textContaining('42 ms')).style?.color,
          AppColors.getTextSecondaryColor(theme.brightness),
        );

        await pumpCard(tester, theme: theme, status: failed);
        await tester.pump(const Duration(seconds: 1));
        expect(
          tester.widget<Text>(find.text('Boom')).style?.color,
          theme.colorScheme.error,
        );
      }
    });

    testWidgets('swaps the menu for a spinner while deleting', (tester) async {
      await pumpCard(tester, isDeleting: true);

      expect(find.byTooltip('More actions'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
    });

    testWidgets('keeps 48 px targets for its inline actions', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpCard(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('gives the name the width the fixed actions leave', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpCard(tester);

      final info = find.ancestor(
        of: find.text('Box'),
        matching: find.byType(Expanded),
      );
      expect(info, findsOneWidget);
      final card = tester.getSize(find.byType(ServerCard)).width;
      final actions =
          tester.getSize(find.byTooltip('Edit server')).width +
          tester.getSize(find.byTooltip('More actions')).width;
      expect(actions, lessThanOrEqualTo(card / 2));
    });
  });

  testWidgets('a short screen with an error and large text scrolls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = FakeServerRepository()
      ..listError = StateError('prefs unavailable');
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: ServersScreen(repository: repository, onActiveChanged: () {}),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('prefs unavailable'), findsOneWidget);
  });
}
