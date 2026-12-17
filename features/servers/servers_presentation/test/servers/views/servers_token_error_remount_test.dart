import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:servers_presentation/servers_presentation.dart';

import '../../support/fake_server_repository.dart';

const _message = 'Could not update the token in the Keychain.';

/// Remounts [ServersScreen] synchronously on every active change, simulating
/// the keyed remount the router performs when the app swaps its dependencies.
class _RemountingHost extends StatefulWidget {
  const _RemountingHost({required this.repository, required this.onRemount});

  final ServerRepository repository;
  final VoidCallback onRemount;

  @override
  State<_RemountingHost> createState() => _RemountingHostState();
}

class _RemountingHostState extends State<_RemountingHost> {
  int _generation = 0;

  @override
  Widget build(BuildContext context) {
    return ServersScreen(
      key: ValueKey(_generation),
      repository: widget.repository,
      onActiveChanged: () {
        widget.onRemount();
        setState(() => _generation++);
      },
    );
  }
}

void main() {
  Future<void> pumpHost(
    WidgetTester tester,
    FakeServerRepository repository,
    VoidCallback onRemount,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: _RemountingHost(repository: repository, onRemount: onRemount),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('server-save-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets('adding the first server keeps the token error after the '
      'screen remounts', (tester) async {
    final repository = FakeServerRepository(servers: [])
      ..saveTokenError = const TokenStorageException();
    var remounts = 0;
    await pumpHost(tester, repository, () => remounts++);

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
    await tester.enterText(
      find.byKey(const Key('server-token-field')),
      'secret',
    );
    await save(tester);

    expect(remounts, 1);
    expect(find.text('Studio'), findsOneWidget);
    expect(find.text(_message), findsOneWidget);
  });

  testWidgets('editing the active server URL keeps the token error after '
      'the screen remounts', (tester) async {
    final repository = FakeServerRepository()
      ..saveTokenError = const TokenStorageException();
    var remounts = 0;
    await pumpHost(tester, repository, () => remounts++);

    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('server-url-field')),
      'http://10.0.0.7:1234',
    );
    await tester.enterText(find.byKey(const Key('server-token-field')), 'new');
    await save(tester);

    expect(remounts, 1);
    expect(find.text('http://10.0.0.7:1234'), findsOneWidget);
    expect(find.text(_message), findsOneWidget);
  });
}
