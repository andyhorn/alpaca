import 'package:alpaca_app/src/app_dependencies.dart';
import 'package:alpaca_app/src/views/web_proxy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> pumpEditor(
    WidgetTester tester, {
    required VoidCallback onSaved,
    Map<String, Object> initial = const {},
  }) async {
    SharedPreferences.setMockInitialValues(initial);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WebProxyEditor(onSaved: onSaved)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('prefills the stored template and saves a new one',
      (tester) async {
    var saved = 0;
    await pumpEditor(
      tester,
      onSaved: () => saved++,
    );

    await tester.enterText(
      find.byKey(const Key('proxy-url-field')),
      'http://localhost:8787/?url={url}',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(saved, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString(webFetchProxyKey),
      'http://localhost:8787/?url={url}',
    );
  });

  testWidgets('draws the design\'s unfilled field with a primary focus ring', (
    tester,
  ) async {
    await pumpEditor(tester, onSaved: () {});

    final field = tester.widget<TextField>(
      find.byKey(const Key('proxy-url-field')),
    );
    final decoration = field.decoration!;
    final scheme = Theme.of(tester.element(find.byType(WebProxyEditor)))
        .colorScheme;

    expect(decoration.filled, isFalse);
    expect(
      (decoration.enabledBorder! as OutlineInputBorder).borderSide.color,
      scheme.outline,
    );
    expect(
      (decoration.focusedBorder! as OutlineInputBorder).borderSide.color,
      scheme.primary,
    );
    expect(decoration.labelText, 'Web fetch proxy (optional)');
  });

  testWidgets('shows the stored value on load', (tester) async {
    var saved = 0;
    await pumpEditor(
      tester,
      onSaved: () => saved++,
      initial: {webFetchProxyKey: 'http://stored/?url={url}'},
    );

    expect(
      tester
          .widget<TextField>(find.byKey(const Key('proxy-url-field')))
          .controller!
          .text,
      'http://stored/?url={url}',
    );
  });

  testWidgets('rejects a template without {url}', (tester) async {
    var saved = 0;
    await pumpEditor(tester, onSaved: () => saved++);

    await tester.enterText(find.byKey(const Key('proxy-url-field')), 'http://nope');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(saved, 0);
    expect(find.text('The template must contain {url}'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(webFetchProxyKey), isNull);
  });

  testWidgets('removes the pref when saved empty', (tester) async {
    var saved = 0;
    await pumpEditor(
      tester,
      onSaved: () => saved++,
      initial: {webFetchProxyKey: 'http://stored/?url={url}'},
    );

    await tester.enterText(find.byKey(const Key('proxy-url-field')), '');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(saved, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(webFetchProxyKey), isNull);
  });
}
