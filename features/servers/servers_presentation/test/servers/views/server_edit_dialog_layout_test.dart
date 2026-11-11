import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:servers_presentation/servers_presentation.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  testWidgets('lays the add server dialog out like the board', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Ahem, the test default, is not Figtree and changes the field heights.
    final figtree = FontLoader('packages/ui_kit/Figtree');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final bytes = File(
        '../../../shared/ui_kit/assets/fonts/figtree/Figtree-$weight.ttf',
      ).readAsBytesSync();
      figtree.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await figtree.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => ServerEditDialog.show(
              context,
              profile: null,
              onTest: (url, backendType) async =>
                  ConnectionTest.failure('unused'),
              onSubmitted: (name, url, backendType) {},
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final dialog = tester.getRect(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(dialog.width, 358);
    expect(dialog.left, 16);

    final selector = tester.getRect(find.byKey(const Key('backend-selector')));
    expect(selector.left - dialog.left, 24);
    expect(selector.width, 310);
    expect(selector.height, 48);

    final name = tester.getRect(find.byKey(const Key('server-name-field')));
    expect(name.width, 310);
    expect(name.height, 56);

    final buttons = [
      for (final key in const [
        Key('server-test-button'),
        Key('server-save-button'),
      ])
        tester.getRect(find.byKey(key)),
    ];
    expect(buttons.map((rect) => rect.height), everyElement(48));
    expect(buttons[1].left - buttons[0].right, 8);
    expect(dialog.right - buttons[1].right, 24);
    expect(dialog.bottom - buttons[1].bottom, 24);
  });
}
