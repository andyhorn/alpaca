import 'dart:async';
import 'dart:convert';

import '../models/message.dart';
import '../repositories/chat_repository.dart';
import '../tools/tools.dart';

class SendMessageRequest {
  final String sessionId;
  final String message;
  final String modelName;
  final List<Message> history;
  final List<ChatTool> tools;

  /// The system prompt sent with every repository call of the turn; null or
  /// blank sends none.
  final String? systemPrompt;

  const SendMessageRequest({
    required this.sessionId,
    required this.message,
    required this.modelName,
    this.history = const [],
    this.tools = const [],
    this.systemPrompt,
  });
}

/// Sends a message and streams the response, running the tool loop when tools
/// are requested.
///
/// Without tools, the turn is a single repository round-trip. With tools, the
/// model may answer with tool calls; the matching [ChatTool] runs, the result
/// is appended to the conversation, and the model gets another turn — at most
/// [maxToolRounds] times per submitted message.
class SendMessage {
  const SendMessage(this.repository);

  final ChatRepository repository;

  /// Hard bound on tool executions per submitted message, so a model that
  /// keeps calling tools cannot loop forever.
  static const int maxToolRounds = 20;

  /// Streams the reply to [request].
  ///
  /// Cancelling the returned subscription cancels the active repository
  /// stream at once, even while it is silent, and no further tool or round
  /// starts. A tool already running is not interrupted; its result is dropped.
  Stream<ChatUpdate> call(SendMessageRequest request) {
    final turn = _Turn();
    late final StreamController<ChatUpdate> controller;
    controller = StreamController<ChatUpdate>(
      onListen: () => unawaited(_drive(request, controller, turn)),
      onPause: turn.pause,
      onResume: turn.resume,
      onCancel: turn.cancel,
    );
    return controller.stream;
  }

  Future<void> _drive(
    SendMessageRequest request,
    StreamController<ChatUpdate> controller,
    _Turn turn,
  ) async {
    try {
      await _runTurn(request, controller, turn);
    } catch (error, stackTrace) {
      if (!turn.cancelled) controller.addError(error, stackTrace);
    } finally {
      unawaited(controller.close());
    }
  }

  Future<void> _runTurn(
    SendMessageRequest request,
    StreamController<ChatUpdate> controller,
    _Turn turn,
  ) async {
    void emit(ChatUpdate update) {
      if (!turn.cancelled) controller.add(update);
    }

    final registry = ToolRegistry(request.tools);
    if (registry.specs.isEmpty) {
      await turn.relay(
        repository.sendMessage(
          message: request.message,
          modelName: request.modelName,
          history: request.history,
          systemPrompt: request.systemPrompt,
        ),
        (update) {
          emit(update);
          return false;
        },
      );
      return;
    }

    var history = List<Message>.of(request.history);
    var message = request.message;
    TokenUsage? total;

    for (var round = 1; round <= maxToolRounds; round++) {
      final turnContent = StringBuffer();
      final calls = <ToolCall>[];
      TokenUsage? usage;
      var failed = false;

      await turn.relay(
        repository.sendMessage(
          message: message,
          modelName: request.modelName,
          history: history,
          tools: registry.specs,
          systemPrompt: request.systemPrompt,
        ),
        (update) {
          if (update.isError) {
            emit(update);
            failed = true;
            return true;
          }
          if (update.isComplete) {
            // The stream ended; whether this turn is over is decided below
            // from the tool calls the model issued.
            usage = update.usage;
            if (usage case final reported?) total = _sum(total, reported);
            return false;
          }
          if (update.type == ChatUpdateType.tool && update.toolName != null) {
            calls.add(
              ToolCall(
                id: update.toolCallId,
                name: update.toolName!,
                arguments: update.toolArguments ?? '',
              ),
            );
            return false;
          }
          emit(update);
          if (update.content case final content? when content.isNotEmpty) {
            turnContent.write(content);
          }
          return false;
        },
      );
      if (failed || turn.cancelled) return;

      if (calls.isEmpty) {
        emit(
          ChatUpdate(
            type: ChatUpdateType.complete,
            done: true,
            usage: usage,
            // A round that reported nothing must not hide the rounds that did.
            totalUsage: round > 1 ? total : null,
          ),
        );
        return;
      }

      // The repository appends the user turn itself, so it is logged once and
      // follow-up rounds continue from the transcript with an empty message.
      final results = <ToolResult>[];
      for (final call in calls) {
        final outcome = await _run(registry, call);
        if (turn.cancelled) return;
        final result = ToolResult(
          toolCallId: call.id,
          content: outcome.content,
          success: outcome.success,
        );
        results.add(result);
        emit(
          ChatUpdate(
            type: ChatUpdateType.tool,
            toolCallId: call.id,
            toolName: call.name,
            toolArguments: call.arguments,
            toolResult: result.content,
            toolSuccess: result.success,
          ),
        );
      }

      history = [
        ...history,
        if (round == 1) Message(role: Role.user, content: request.message),
        Message(
          role: Role.assistant,
          content: turnContent.toString(),
          toolCalls: calls,
        ),
        for (final result in results)
          Message(role: .tool, content: result.content, toolResults: [result]),
      ];
      message = '';
    }

    emit(
      ChatUpdate(
        type: ChatUpdateType.error,
        error:
            'Stopped after $maxToolRounds tool rounds without a final answer.',
      ),
    );
  }

  static TokenUsage _sum(TokenUsage? total, TokenUsage next) {
    if (total == null) return next;
    return TokenUsage(
      promptTokens: _add(total.promptTokens, next.promptTokens),
      completionTokens: _add(total.completionTokens, next.completionTokens),
    );
  }

  static int? _add(int? a, int? b) => a == null ? b : (b == null ? a : a + b);

  static Future<({bool success, String content})> _run(
    ToolRegistry registry,
    ToolCall call,
  ) async {
    final tool = registry.lookup(call.name);
    if (tool == null) {
      return (success: false, content: 'Unknown tool: ${call.name}');
    }
    final arguments = _decodeArguments(call.arguments);
    if (arguments == null) {
      return (
        success: false,
        content: 'The tool arguments were not valid JSON: ${call.arguments}',
      );
    }
    try {
      return await tool.execute(arguments);
    } catch (error) {
      return (success: false, content: 'The tool failed: $error');
    }
  }

  /// Decodes the JSON-encoded arguments the server sends; `null` when they are
  /// not a JSON object.
  static Map<String, Object?>? _decodeArguments(String arguments) {
    try {
      if (jsonDecode(arguments) case final Map<String, Object?> map) {
        return map;
      }
      return null;
    } on FormatException {
      return null;
    }
  }
}

class _Turn {
  var cancelled = false;
  var _paused = false;
  StreamSubscription<ChatUpdate>? _active;
  Completer<void>? _roundEnded;

  Future<void> relay(
    Stream<ChatUpdate> source,
    bool Function(ChatUpdate update) onUpdate,
  ) {
    if (cancelled) return Future.value();
    final ended = _roundEnded = Completer<void>();
    void end() {
      if (!ended.isCompleted) ended.complete();
    }

    final subscription = _active = source.listen(
      (update) {
        if (onUpdate(update)) {
          unawaited(_active?.cancel());
          end();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!ended.isCompleted) ended.completeError(error, stackTrace);
      },
      onDone: end,
      cancelOnError: true,
    );
    if (_paused) subscription.pause();
    return ended.future;
  }

  Future<void> cancel() {
    cancelled = true;
    final ended = _roundEnded;
    if (ended != null && !ended.isCompleted) ended.complete();
    return _active?.cancel() ?? Future.value();
  }

  void pause() {
    _paused = true;
    _active?.pause();
  }

  void resume() {
    _paused = false;
    _active?.resume();
  }
}
