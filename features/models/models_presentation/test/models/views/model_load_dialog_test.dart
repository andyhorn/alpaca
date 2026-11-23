import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_presentation/models_presentation.dart';

void main() {
  Future<void> openDialog(
    WidgetTester tester, {
    int? maxContextLength,
    int initial = 4096,
    required void Function(int?) onResult,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final result = await ModelLoadDialog.show(
                context,
                modelName: 'qwen',
                initialContextLength: initial,
                maxContextLength: maxContextLength,
              );
              onResult(result);
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('context-length-field')), text);
    await tester.tap(find.widgetWithText(FilledButton, 'Load'));
    await tester.pumpAndSettle();
  }

  testWidgets('returns the entered length', (tester) async {
    int? result;
    await openDialog(
      tester,
      maxContextLength: 262144,
      onResult: (value) => result = value,
    );

    await enter(tester, '8192');

    expect(result, 8192);
    expect(find.byType(ModelLoadDialog), findsNothing);
  });

  testWidgets('shows the cap and rejects a length above it', (tester) async {
    int? result;
    await openDialog(
      tester,
      maxContextLength: 8192,
      onResult: (value) => result = value,
    );
    expect(find.text('Maximum 8,192'), findsOneWidget);

    await enter(tester, '8193');

    expect(find.text('At most 8,192'), findsOneWidget);
    expect(find.byType(ModelLoadDialog), findsOneWidget);
    expect(result, isNull);
  });

  testWidgets('accepts the cap itself', (tester) async {
    int? result;
    await openDialog(
      tester,
      maxContextLength: 8192,
      onResult: (value) => result = value,
    );

    await enter(tester, '8192');

    expect(result, 8192);
  });

  testWidgets('rejects zero and empty input', (tester) async {
    await openDialog(tester, onResult: (_) {});

    await enter(tester, '0');
    expect(find.text('Enter a whole number greater than 0'), findsOneWidget);

    await enter(tester, '');
    expect(find.text('Enter a whole number greater than 0'), findsOneWidget);
    expect(find.byType(ModelLoadDialog), findsOneWidget);
  });

  testWidgets('allows any length when the maximum is unknown', (tester) async {
    int? result;
    await openDialog(tester, onResult: (value) => result = value);
    expect(find.textContaining('Maximum'), findsNothing);

    await enter(tester, '999999999');

    expect(result, 999999999);
  });

  testWidgets('clamps an initial value above the cap', (tester) async {
    await openDialog(
      tester,
      maxContextLength: 2048,
      initial: 4096,
      onResult: (_) {},
    );

    final field = tester.widget<TextFormField>(
      find.byKey(const Key('context-length-field')),
    );
    expect(field.controller?.text, '2048');
  });

  testWidgets('cancel returns null', (tester) async {
    var called = false;
    int? result = 1;
    await openDialog(
      tester,
      onResult: (value) {
        called = true;
        result = value;
      },
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(called, isTrue);
    expect(result, isNull);
  });
}
