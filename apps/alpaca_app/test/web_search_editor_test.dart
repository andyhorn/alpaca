import 'package:alpaca_app/src/app_dependencies.dart';
import 'package:alpaca_app/src/views/web_search_editor.dart';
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
        home: Scaffold(body: WebSearchEditor(onSaved: onSaved)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  const exaField = Key('search-key-field-exa');
  const braveField = Key('search-key-field-brave');

  testWidgets('starts off with no key field', (tester) async {
    await pumpEditor(tester, onSaved: () {});

    expect(find.byKey(exaField), findsNothing);
    expect(find.byKey(braveField), findsNothing);
  });

  testWidgets('loads the stored provider and its key, obscured', (
    tester,
  ) async {
    await pumpEditor(
      tester,
      onSaved: () {},
      initial: {
        webSearchProviderKey: webSearchProviderBrave,
        webSearchBraveKeyKey: 'brave-secret',
      },
    );

    final field = tester.widget<TextField>(find.byKey(braveField));
    expect(field.controller!.text, 'brave-secret');
    expect(field.obscureText, isTrue);
    expect(find.text('Get a key at brave.com/search/api.'), findsOneWidget);
  });

  testWidgets('saves the provider and its key', (tester) async {
    var saved = 0;
    await pumpEditor(tester, onSaved: () => saved++);

    await choose(tester, 'Exa');
    expect(find.text('Get a key at exa.ai.'), findsOneWidget);
    await tester.enterText(find.byKey(exaField), '  exa-secret ');
    await save(tester);

    expect(saved, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(webSearchProviderKey), webSearchProviderExa);
    expect(prefs.getString(webSearchExaKeyKey), 'exa-secret');
  });

  testWidgets('rejects a provider with an empty key', (tester) async {
    var saved = 0;
    await pumpEditor(tester, onSaved: () => saved++);

    await choose(tester, 'Brave');
    await save(tester);

    expect(saved, 0);
    expect(find.text('Enter an API key to use Brave'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(webSearchProviderKey), isNull);
  });

  testWidgets('switching providers keeps the other key', (tester) async {
    var saved = 0;
    await pumpEditor(
      tester,
      onSaved: () => saved++,
      initial: {
        webSearchProviderKey: webSearchProviderExa,
        webSearchExaKeyKey: 'exa-secret',
        webSearchBraveKeyKey: 'brave-secret',
      },
    );

    await choose(tester, 'Brave');
    await save(tester);

    expect(saved, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(webSearchProviderKey), webSearchProviderBrave);
    expect(prefs.getString(webSearchExaKeyKey), 'exa-secret');
    expect(prefs.getString(webSearchBraveKeyKey), 'brave-secret');
  });

  testWidgets('Off removes the provider pref but keeps keys', (tester) async {
    var saved = 0;
    await pumpEditor(
      tester,
      onSaved: () => saved++,
      initial: {
        webSearchProviderKey: webSearchProviderExa,
        webSearchExaKeyKey: 'exa-secret',
      },
    );

    await choose(tester, 'Off');
    await save(tester);

    expect(saved, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(webSearchProviderKey), isFalse);
    expect(prefs.getString(webSearchExaKeyKey), 'exa-secret');
  });

  testWidgets('removes a key pref when emptied', (tester) async {
    var saved = 0;
    await pumpEditor(
      tester,
      onSaved: () => saved++,
      initial: {webSearchBraveKeyKey: 'brave-secret'},
    );

    await choose(tester, 'Brave');
    await tester.enterText(find.byKey(braveField), '');
    await choose(tester, 'Off');
    await save(tester);

    expect(saved, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(webSearchBraveKeyKey), isFalse);
  });
}
