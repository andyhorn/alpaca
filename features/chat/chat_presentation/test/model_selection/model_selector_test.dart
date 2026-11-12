import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/src/model_selection/views/model_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

OllamaModel _model(
  String name, {
  int size = 5 * 1024 * 1024 * 1024,
  ModelDetails? details,
}) {
  return OllamaModel(
    name: name,
    model: name,
    modifiedAt: DateTime(2026),
    size: size,
    digest: 'digest-$name',
    details: details,
  );
}

Widget _host(ModelSelector selector) {
  return MaterialApp(
    home: Scaffold(appBar: AppBar(title: selector)),
  );
}

double _effectiveOpacity(Finder finder) {
  var opacity = 1.0;
  finder.evaluate().first.visitAncestorElements((element) {
    final widget = element.widget;
    if (widget is FadeTransition) opacity *= widget.opacity.value;
    if (widget is Opacity) opacity *= widget.opacity;
    return true;
  });
  return opacity;
}

void main() {
  testWidgets('renders nothing when the server reported no models', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        ModelSelector(
          models: const [],
          selectedModel: null,
          onSelected: (_) {},
        ),
      ),
    );

    expect(find.text('Select model'), findsNothing);
  });

  testWidgets('shows the selected model name when closed', (tester) async {
    await tester.pumpWidget(
      _host(
        ModelSelector(
          models: [_model('llama3:latest')],
          selectedModel: 'llama3:latest',
          onSelected: (_) {},
        ),
      ),
    );

    expect(find.text('llama3:latest'), findsOneWidget);
  });

  testWidgets('lists details in the open menu', (tester) async {
    await tester.pumpWidget(
      _host(
        ModelSelector(
          models: [
            _model(
              'nemotron:latest',
              details: ModelDetails(
                parameterSize: '8B',
                quantizationLevel: 'Q4_K_M',
              ),
            ),
          ],
          selectedModel: null,
          onSelected: (_) {},
        ),
      ),
    );

    await tester.tap(find.byType(MenuAnchor));
    await tester.pumpAndSettle();

    expect(find.text('8B · Q4_K_M · 5.0 GB'), findsOneWidget);
  });

  testWidgets('omits missing details gracefully', (tester) async {
    await tester.pumpWidget(
      _host(
        ModelSelector(
          models: [_model('llama3', details: null, size: 500 * 1024 * 1024)],
          selectedModel: null,
          onSelected: (_) {},
        ),
      ),
    );

    await tester.tap(find.byType(MenuAnchor));
    await tester.pumpAndSettle();

    expect(find.text('500 MB'), findsOneWidget);
  });

  testWidgets('reports the picked model name', (tester) async {
    String? picked;
    await tester.pumpWidget(
      _host(
        ModelSelector(
          models: [_model('llama3'), _model('mistral')],
          selectedModel: 'llama3',
          onSelected: (name) => picked = name,
        ),
      ),
    );

    await tester.tap(find.byType(MenuAnchor));
    await tester.pumpAndSettle();
    await tester.tap(find.text('mistral').last);
    await tester.pumpAndSettle();

    expect(picked, 'mistral');
  });

  testWidgets('shows only the name when closed, details once open', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        ModelSelector(
          models: [_model('llama3:latest')],
          selectedModel: 'llama3:latest',
          onSelected: (_) {},
        ),
      ),
    );

    expect(find.text('5.0 GB'), findsNothing);

    await tester.tap(find.byType(MenuAnchor));
    await tester.pumpAndSettle();

    expect(find.text('5.0 GB'), findsOneWidget);
  });

  testWidgets('shows every option fully opaque on the first frame it opens', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        ModelSelector(
          models: [_model('llama3'), _model('mistral')],
          selectedModel: 'llama3',
          onSelected: (_) {},
        ),
      ),
    );

    await tester.tap(find.text('llama3'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    final mistral = find.text('mistral');
    expect(mistral, findsOneWidget);
    expect(_effectiveOpacity(mistral), 1.0);
  });
}
