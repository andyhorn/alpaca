import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models_presentation/src/models/views/model_delete_dialog.dart';

void main() {
  Future<void> pumpDialog(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ModelDeleteDialog.show(context, 'llama3'),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('names the model and warns its files will be removed', (
    tester,
  ) async {
    await pumpDialog(tester);

    expect(find.text('Delete model?'), findsOneWidget);
    expect(
      find.text(
        '"llama3" will be deleted from this server. Its downloaded '
        'files will be removed and it cannot be undone.',
      ),
      findsOneWidget,
    );
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('cancel dismisses without confirming', (tester) async {
    await pumpDialog(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(ModelDeleteDialog), findsNothing);
  });

  testWidgets('delete confirms', (tester) async {
    await pumpDialog(tester);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.byType(ModelDeleteDialog), findsNothing);
  });
}
