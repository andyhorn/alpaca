import 'package:alpaca_app/src/app_dependencies.dart';
import 'package:alpaca_app/src/views/settings_screen.dart';
import 'package:alpaca_app/src/views/web_proxy_editor.dart';
import 'package:alpaca_app/src/views/web_search_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> pumpSettings(
    WidgetTester tester, {
    required bool isWeb,
    required VoidCallback onSaved,
  }) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(isWeb: isWeb, onSaved: onSaved),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('native shows the search editor and not the proxy editor', (
    tester,
  ) async {
    await pumpSettings(tester, isWeb: false, onSaved: () {});

    expect(find.text('Settings'), findsOneWidget);
    expect(find.byType(WebSearchEditor), findsOneWidget);
    expect(find.byType(WebProxyEditor), findsNothing);
  });

  testWidgets('web shows the proxy editor and not the search editor', (
    tester,
  ) async {
    await pumpSettings(tester, isWeb: true, onSaved: () {});

    expect(find.text('Settings'), findsOneWidget);
    expect(find.byType(WebProxyEditor), findsOneWidget);
    expect(find.byType(WebSearchEditor), findsNothing);
  });

  testWidgets('native fires onSaved after saving the search provider', (
    tester,
  ) async {
    var saved = 0;
    await pumpSettings(tester, isWeb: false, onSaved: () => saved++);

    await tester.tap(find.text('Off'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(saved, 1);
  });

  testWidgets('web fires onSaved after saving the proxy', (tester) async {
    var saved = 0;
    await pumpSettings(tester, isWeb: true, onSaved: () => saved++);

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
}
