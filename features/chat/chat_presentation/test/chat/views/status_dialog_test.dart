import 'dart:async';

import 'package:chat_domain/chat_domain.dart';
import 'package:chat_presentation/chat_presentation.dart';
import 'package:chat_presentation/src/chat/views/status_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final messages = [
    Message(role: Role.user, content: 'Fetch it'),
    Message(
      role: Role.assistant,
      content: '',
      toolCalls: [
        ToolCall(id: 'c1', name: 'fetch_url', arguments: '{}'),
        ToolCall(id: 'c2', name: 'fetch_url', arguments: '{}'),
      ],
      usage: const TokenUsage(promptTokens: 1000, completionTokens: 100),
    ),
    Message(
      role: Role.tool,
      content: 'ok',
      toolResults: [
        ToolResult(toolCallId: 'c1', content: 'ok', success: true),
        ToolResult(toolCallId: 'c2', content: 'boom', success: false),
      ],
    ),
    Message(role: Role.user, content: 'Thanks'),
    Message(
      role: Role.assistant,
      content: 'Done',
      usage: const TokenUsage(promptTokens: 234, completionTokens: 467),
    ),
  ];

  ChatState stateWith({
    List<Message>? withMessages,
    String? serverUrl = 'http://localhost:11434',
    DateTime? createdAt,
  }) {
    return ChatState(
      status: ChatConversationStatus.ready,
      selectedModel: 'llama3',
      messages: withMessages ?? messages,
      serverUrl: serverUrl,
      createdAt: createdAt ?? DateTime(2026, 11, 12, 14, 2),
    );
  }

  Finder valueOf(String label) {
    return find.descendant(
      of: find.ancestor(of: find.text(label), matching: find.byType(Row)),
      matching: find.byType(Text),
    );
  }

  String textOf(WidgetTester tester, String label) {
    return tester
        .widgetList<Text>(valueOf(label))
        .map((text) => text.data)
        .whereType<String>()
        .where((data) => data != label)
        .join();
  }

  String formatted(DateTime time) {
    const localizations = DefaultMaterialLocalizations();
    final date = localizations.formatMediumDate(time);
    final clock = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(time));
    return '$date, $clock';
  }

  Future<void> pumpDialog(
    WidgetTester tester, {
    required ChatState state,
    required Future<int?> Function() loader,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) =>
                  StatusDialog(state: state, loadContextLength: loader),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('renders every row', (tester) async {
    await pumpDialog(tester, state: stateWith(), loader: () async => 8192);

    expect(find.text('Conversation status'), findsOneWidget);
    for (final label in [
      'Model',
      'Server',
      'Messages',
      'Tool calls',
      'Created',
      'Updated',
      'Tokens',
      'Context',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('llama3'), findsOneWidget);
    expect(find.text('http://localhost:11434'), findsOneWidget);
    expect(find.text('2 sent · 2 replies'), findsOneWidget);
    expect(find.text('fetch_url ×2 · 1 failed'), findsOneWidget);
    expect(
      find.text('1,234 prompt · 567 completion processed'),
      findsOneWidget,
    );
    expect(find.text('701 / 8,192 tokens'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('formats the created and updated times', (tester) async {
    final updatedAt = DateTime(2026, 11, 13, 9, 30);
    final dated = [
      Message(role: Role.user, content: 'Hi', createdAt: updatedAt),
    ];
    await pumpDialog(
      tester,
      state: stateWith(withMessages: dated),
      loader: () async => null,
    );

    expect(textOf(tester, 'Created'), formatted(DateTime(2026, 11, 12, 14, 2)));
    expect(textOf(tester, 'Created'), endsWith('2:02 PM'));
    expect(textOf(tester, 'Updated'), formatted(updatedAt));
    expect(textOf(tester, 'Updated'), endsWith('9:30 AM'));
  });

  testWidgets('reads Unknown for missing times', (tester) async {
    await pumpDialog(
      tester,
      state: const ChatState(status: ChatConversationStatus.ready),
      loader: () async => null,
    );

    expect(textOf(tester, 'Created'), 'Unknown');
    expect(textOf(tester, 'Updated'), 'Unknown');
  });

  testWidgets('pluralizes the reply count', (tester) async {
    final single = [
      Message(role: Role.user, content: 'Hi'),
      Message(role: Role.assistant, content: 'Hello'),
    ];
    await pumpDialog(
      tester,
      state: stateWith(withMessages: single),
      loader: () async => null,
    );

    expect(find.text('1 sent · 1 reply'), findsOneWidget);
  });

  testWidgets('falls back for a missing model and server', (tester) async {
    await pumpDialog(
      tester,
      state: const ChatState(status: ChatConversationStatus.ready),
      loader: () async => null,
    );

    expect(textOf(tester, 'Model'), 'None');
    expect(textOf(tester, 'Tool calls'), 'None');
    expect(find.text('Current server'), findsOneWidget);
    expect(find.text('0 sent · 0 replies'), findsOneWidget);
  });

  testWidgets('shows an unknown window when the loader returns null', (
    tester,
  ) async {
    await pumpDialog(tester, state: stateWith(), loader: () async => null);

    expect(
      find.text('701 tokens · Unknown (model not loaded)'),
      findsOneWidget,
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('shows an unknown window when the loader throws', (tester) async {
    await pumpDialog(
      tester,
      state: stateWith(),
      loader: () async => throw Exception('offline'),
    );

    expect(
      find.text('701 tokens · Unknown (model not loaded)'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reports missing usage', (tester) async {
    final unreported = [
      Message(role: Role.user, content: 'Hi'),
      Message(role: Role.assistant, content: 'Hello'),
    ];
    await pumpDialog(
      tester,
      state: stateWith(withMessages: unreported),
      loader: () async => 4096,
    );

    expect(find.text('Not reported'), findsOneWidget);
    expect(
      find.text('Not reported by server · 4,096 token window'),
      findsOneWidget,
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('shows None when there are no tool calls', (tester) async {
    await pumpDialog(
      tester,
      state: stateWith(
        withMessages: [Message(role: Role.user, content: 'Hi')],
      ),
      loader: () async => null,
    );

    expect(textOf(tester, 'Tool calls'), 'None');
    expect(textOf(tester, 'Model'), 'llama3');
  });

  testWidgets('shows a spinner while the context window loads', (tester) async {
    final completer = Completer<int?>();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatusDialog(
          state: stateWith(),
          loadContextLength: () {
            calls++;
            return completer.future;
          },
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('701 / 8,192 tokens'), findsNothing);

    completer.complete(8192);
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('701 / 8,192 tokens'), findsOneWidget);
    expect(calls, 1);
  });

  testWidgets('Close dismisses the dialog', (tester) async {
    await pumpDialog(tester, state: stateWith(), loader: () async => 8192);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Conversation status'), findsNothing);
  });
}
