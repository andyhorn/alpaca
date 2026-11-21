import 'dart:async';

import 'package:chat_domain/chat_domain.dart';
import 'package:flutter_test/flutter_test.dart';

/// A repository whose every `sendMessage` call hands out a controllable
/// stream, so a test decides when (and whether) the source emits.
class _ControlledRepository extends Fake implements ChatRepository {
  final List<StreamController<ChatUpdate>> sources = [];
  final List<bool> cancelled = [];

  @override
  Stream<ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<Message> history = const [],
    List<ToolSpec> tools = const [],
    String? systemPrompt,
  }) {
    final index = sources.length;
    cancelled.add(false);
    final source = StreamController<ChatUpdate>(
      onCancel: () => cancelled[index] = true,
    );
    sources.add(source);
    return source.stream;
  }
}

class _GatedTool implements ChatTool {
  final Completer<({bool success, String content})> gate = Completer();
  var started = false;

  @override
  String get name => 'web_fetch';

  @override
  String get description => 'Fetches a page.';

  @override
  Map<String, Object?> get parameters => const {'type': 'object'};

  @override
  Future<({bool success, String content})> execute(
    Map<String, Object?> arguments,
  ) {
    started = true;
    return gate.future;
  }
}

const _toolCall = ChatUpdate(
  type: ChatUpdateType.tool,
  toolCallId: 'call-1',
  toolName: 'web_fetch',
  toolArguments: '{}',
);

const _complete = ChatUpdate(type: ChatUpdateType.complete, done: true);

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _ControlledRepository repository;
  late _GatedTool tool;
  late SendMessage sendMessage;

  setUp(() {
    repository = _ControlledRepository();
    tool = _GatedTool();
    sendMessage = SendMessage(repository);
  });

  Stream<ChatUpdate> send({bool withTools = false}) {
    return sendMessage(
      SendMessageRequest(
        sessionId: 's1',
        message: 'Hi',
        modelName: 'llama3',
        tools: withTools ? [tool] : const [],
      ),
    );
  }

  for (final withTools in [false, true]) {
    group('SendMessage ${withTools ? 'with' : 'without'} tools', () {
      test('does not call the repository until listened to', () async {
        final stream = send(withTools: withTools);
        await _settle();

        expect(repository.sources, isEmpty);

        final subscription = stream.listen((_) {});
        await _settle();

        expect(repository.sources, hasLength(1));
        unawaited(subscription.cancel());
      });

      test('cancel reaches a silent source at once', () async {
        final subscription = send(withTools: withTools).listen((_) {});
        await _settle();

        unawaited(subscription.cancel());
        await _settle();

        expect(repository.cancelled, [true]);
      });

      test('cancel between updates reaches the source at once', () async {
        final updates = <ChatUpdate>[];
        final subscription = send(withTools: withTools).listen(updates.add);
        await _settle();
        repository.sources.single.add(
          const ChatUpdate(type: ChatUpdateType.response, content: 'Hel'),
        );
        await _settle();

        unawaited(subscription.cancel());
        await _settle();

        expect(updates.map((update) => update.content), ['Hel']);
        expect(repository.cancelled, [true]);
      });

      test('pause and resume reach the source', () async {
        final subscription = send(withTools: withTools).listen((_) {});
        await _settle();
        final source = repository.sources.single;

        subscription.pause();
        expect(source.isPaused, isTrue);

        subscription.resume();
        expect(source.isPaused, isFalse);
        unawaited(subscription.cancel());
      });

      test(
        'a source error reaches the listener, then the stream ends',
        () async {
          final errors = <Object>[];
          final finished = Completer<void>();
          send(withTools: withTools)
              .listen((_) {}, onError: errors.add, onDone: finished.complete);
          await _settle();

          repository.sources.single.addError(StateError('boom'));

          await finished.future;
          expect(errors.single, isA<StateError>());
        },
      );
    });
  }

  group('SendMessage tool rounds', () {
    test('cancel during a running tool returns without waiting and starts '
        'no further round', () async {
      final updates = <ChatUpdate>[];
      final subscription = send(withTools: true).listen(updates.add);
      await _settle();
      repository.sources.single
        ..add(_toolCall)
        ..add(_complete);
      await repository.sources.single.close();
      await _settle();
      expect(tool.started, isTrue);

      var cancelReturned = false;
      unawaited(subscription.cancel().then((_) => cancelReturned = true));
      await _settle();

      expect(cancelReturned, isTrue);

      tool.gate.complete((success: true, content: 'page'));
      await _settle();

      expect(repository.sources, hasLength(1));
      expect(updates, isEmpty);
    });

    test('still completes a turn that is not cancelled', () async {
      final updates = <ChatUpdate>[];
      final finished = Completer<void>();
      send(withTools: true).listen(updates.add, onDone: finished.complete);
      await _settle();
      repository.sources.single
        ..add(_toolCall)
        ..add(_complete);
      await repository.sources.single.close();
      await _settle();

      tool.gate.complete((success: true, content: 'page'));
      await _settle();
      repository.sources.last
        ..add(const ChatUpdate(type: ChatUpdateType.response, content: 'Done'))
        ..add(_complete);
      await repository.sources.last.close();
      await finished.future;

      expect(updates.map((update) => update.type), [
        ChatUpdateType.tool,
        ChatUpdateType.response,
        ChatUpdateType.complete,
      ]);
      expect(updates.last.totalUsage, isNull);
    });
  });
}
