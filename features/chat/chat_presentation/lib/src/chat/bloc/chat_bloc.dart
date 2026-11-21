import 'dart:async';

import 'package:chat_domain/chat_domain.dart';
import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:patch/patch.dart';
import 'package:stream_transform/stream_transform.dart';
import 'package:utils/utils.dart';

import 'chat_event.dart';
import 'chat_state.dart';

/// Owns one chat conversation: model loading and selection, sending messages,
/// consuming the streamed response, and saving progress as it happens.
class ChatBloc extends Bloc<ChatEvent, ChatState> {
  ChatBloc({
    required this.sessionId,
    required this.listModels,
    required this.sendMessage,
    required this.selectModel,
    required this.getSelectedModel,
    required this.saveSession,
    required this.getChatSession,
    required this.deleteSession,
    this.tools = const [],
    this.resolveSystemPrompt,
  }) : super(const ChatState()) {
    on<ChatStarted>(_onStarted);
    on<ChatPersistingEvent>(_onPersisting);
    on<ChatStopped>(_onStopped);
    on<ChatModelFallbackNoteDismissed>(_onModelFallbackNoteDismissed);
    on<ChatErrorDismissed>(_onErrorDismissed);
  }

  /// The id of the conversation this bloc owns; resolved against storage on
  /// start, minted upstream for new chats.
  final String sessionId;

  final ListModels listModels;
  final SendMessage sendMessage;
  final SelectModel selectModel;
  final GetSelectedModel getSelectedModel;
  final SaveChatSession saveSession;
  final GetChatSession getChatSession;
  final DeleteChatSession deleteSession;

  /// Tools the model may call during a message turn; empty disables the tool
  /// loop.
  final List<ChatTool> tools;

  /// Resolves the system prompt for a model name; a null or throwing
  /// resolver sends the message without one.
  final Future<String?> Function(String modelName)? resolveSystemPrompt;

  DateTime _sessionCreatedAt = clock.now();
  String? _serverUrl;

  /// Whether the visible note was raised by a served-by mismatch, as opposed
  /// to the restore note, which outlives a submit.
  bool _noteIsServedBy = false;

  /// Whether the current send already raised its served-by note, so a
  /// dismiss mid-stream is not undone by later chunks.
  bool _servedByNoteRaised = false;

  /// What the last clear removed, kept until Undo restores it or a send or
  /// rename makes it stale.
  ({List<Message> messages, String title})? _clearedSnapshot;

  /// Completes when the last queued storage write finishes; each persisting
  /// event waits for the one before it.
  ///
  /// A queue inside the handler rather than a sequential transformer: that
  /// transformer pauses the event stream while a handler runs, and
  /// [Bloc.close] waits for the event stream before it cancels handlers, so
  /// closing mid-reply would wait for the whole reply.
  Future<void> _writes = Future.value();

  /// Completed by [ChatStopped] to end the send in flight; null between
  /// sends. Each send owns its own, so a stop can never reach a later send.
  Completer<void>? _stop;

  @override
  Future<void> close() async {
    if (isClosed) return;
    // A send in flight dies with the bloc; save what has streamed so far
    // before the stream is cancelled.
    if (state.isSending) {
      await _persist();
    }
    return super.close();
  }

  Future<void> _onStarted(ChatStarted event, Emitter<ChatState> emit) async {
    emit(
      state.copyWith(
        status: ChatConversationStatus.starting,
        error: const Value(null),
      ),
    );
    try {
      final models = await listModels();
      final stored = await _loadStoredSession();

      // A stored conversation is restored as-is; otherwise the app-wide
      // default model starts a fresh one.
      String? model;
      String? fallbackNote;
      List<Message> messages = const [];
      String title = 'New chat';
      if (stored case final session?) {
        _sessionCreatedAt = session.createdAt;
        _serverUrl = session.serverUrl;
        title = session.title;
        messages = session.messages;
        model = _resolveSelection(models, session.model);
        if (model != null && model != session.model) {
          fallbackNote = _fallbackNote(session.model, model);
        }
      } else {
        model = _resolveSelection(models, await getSelectedModel());
        _serverUrl = null;
      }

      emit(
        state.copyWith(
          status: ChatConversationStatus.ready,
          models: models,
          selectedModel: Value(model),
          messages: messages,
          title: title,
          modelFallbackNote: Value(fallbackNote),
          serverUrl: Value(_serverUrl),
          createdAt: _sessionCreatedAt,
        ),
      );
      _noteIsServedBy = false;
    } catch (error) {
      emit(
        state.copyWith(
          status: ChatConversationStatus.error,
          error: Value(describeBackendError(error)),
        ),
      );
    }
  }

  /// The stored session for [sessionId], or null; unreadable storage reads
  /// as a fresh conversation.
  Future<ChatSession?> _loadStoredSession() async {
    try {
      return await getChatSession(sessionId);
    } catch (_) {
      return null;
    }
  }

  Future<void> _onPersisting(
    ChatPersistingEvent event,
    Emitter<ChatState> emit,
  ) async {
    // The queue would hold a clear or rename until the reply finishes and
    // then act on that reply; drop it on arrival instead.
    if (state.isSending && (event is ChatCleared || event is ChatRenamed)) {
      return;
    }
    // Taken before the first await so writes run in arrival order.
    final previous = _writes;
    final done = Completer<void>();
    _writes = done.future;
    try {
      await previous;
      // Closing the bloc cancels queued handlers too; a clear still waiting
      // here must not delete the session afterwards.
      if (emit.isDone) return;
      await switch (event) {
        ChatMessageSubmitted() => _onSubmitted(event, emit),
        ChatModelSelected() => _onModelSelected(event, emit),
        ChatCleared() => _onCleared(emit),
        ChatClearUndone() => _onClearUndone(emit),
        ChatRenamed() => _onRenamed(event, emit),
      };
    } finally {
      done.complete();
    }
  }

  Future<void> _onSubmitted(
    ChatMessageSubmitted event,
    Emitter<ChatState> emit,
  ) async {
    final text = event.text.trim();
    final model = state.selectedModel;
    if (text.isEmpty || model == null || state.isSending) return;
    _clearedSnapshot = null;

    // The first user message titles the conversation; later ones must not
    // rewrite it.
    String? title;
    if (state.title == 'New chat') {
      title = _truncateTitle(text);
    }

    // Empty assistant placeholders (a response that failed before its first
    // chunk) are dropped so the model is not sent blank turns; tool-call
    // carriers keep their payloads so the next turn keeps the context.
    final history = state.messages
        .where(
          (message) =>
              message.content.isNotEmpty ||
              (message.toolCalls?.isNotEmpty ?? false),
        )
        .toList();
    final clearsServedByNote = _noteIsServedBy;
    _noteIsServedBy = false;
    _servedByNoteRaised = false;
    final stop = Completer<void>();
    _stop = stop;
    emit(
      state.copyWith(
        status: ChatConversationStatus.sending,
        title: title,
        modelFallbackNote: clearsServedByNote
            ? const Value(null)
            : const Unchanged(),
        messages: [
          ...history,
          Message(role: Role.user, content: text),
          Message(role: Role.assistant, content: ''),
        ],
        error: const Value(null),
      ),
    );

    // The session must exist in storage the moment the send starts: leaving
    // mid-stream would race the close-time save against the list's load.
    await _persist();

    final systemPrompt = await _resolveSystemPrompt(model);

    // A stop during the awaits above must not open a request at all:
    // takeUntil would still subscribe to the source for one microtask.
    if (!stop.isCompleted) {
      final updates = sendMessage(
        SendMessageRequest(
          sessionId: sessionId,
          message: text,
          modelName: model,
          history: history,
          tools: tools,
          systemPrompt: systemPrompt,
        ),
      ).takeUntil(stop.future);
      // takeUntil cancels one microtask after the stop, so an update already
      // queued can still arrive and must not touch the stopped reply.
      await emit.forEach<ChatUpdate>(
        updates,
        onData: (update) => stop.isCompleted
            ? state
            : _applyUpdate(update, requestedModel: model),
        onError: (error, stackTrace) => stop.isCompleted
            ? state
            : state.copyWith(
                status: ChatConversationStatus.error,
                error: Value(describeBackendError(error)),
              ),
      );
    }
    if (identical(_stop, stop)) _stop = null;
    if (state.status == ChatConversationStatus.sending) {
      emit(state.copyWith(status: ChatConversationStatus.ready));
    }
    await _persist();
  }

  void _onStopped(ChatStopped event, Emitter<ChatState> emit) {
    final stop = _stop;
    if (!state.isSending || stop == null || stop.isCompleted) return;
    stop.complete();
    emit(
      state.copyWith(
        status: ChatConversationStatus.ready,
        messages: _markStopped(_withoutTrailingPlaceholder(state.messages)),
      ),
    );
  }

  /// [messages] with a trailing assistant reply flagged as cut short. A tail
  /// that is a tool result has no partial text to flag.
  static List<Message> _markStopped(List<Message> messages) {
    if (messages.isEmpty) return messages;
    final last = messages.last;
    if (last.role != Role.assistant) return messages;
    return [
      ...messages.sublist(0, messages.length - 1),
      last.copyWith(stopped: true),
    ];
  }

  /// [messages] without a trailing assistant turn that never received
  /// anything, which [_persist] would drop anyway.
  static List<Message> _withoutTrailingPlaceholder(List<Message> messages) {
    if (messages.isEmpty) return messages;
    final last = messages.last;
    if (last.role != Role.assistant || !_isEmptyPlaceholder(last)) {
      return messages;
    }
    return messages.sublist(0, messages.length - 1);
  }

  Future<void> _onCleared(Emitter<ChatState> emit) async {
    if (!state.canClear) return;
    _clearedSnapshot = (messages: state.messages, title: state.title);
    emit(
      state.copyWith(
        status: ChatConversationStatus.ready,
        messages: const [],
        title: 'New chat',
        error: const Value(null),
        clearedCount: state.clearedCount + 1,
      ),
    );
    // Awaited so the write queue orders the delete before the next save;
    // best-effort like _persist.
    try {
      await deleteSession(sessionId);
    } catch (_) {
      // The conversation stays cleared on screen even if storage fails.
    }
  }

  Future<void> _onClearUndone(Emitter<ChatState> emit) async {
    final snapshot = _clearedSnapshot;
    if (snapshot == null || state.messages.isNotEmpty || state.isSending) {
      return;
    }
    _clearedSnapshot = null;
    emit(state.copyWith(messages: snapshot.messages, title: snapshot.title));
    await _persist();
  }

  Future<void> _onRenamed(ChatRenamed event, Emitter<ChatState> emit) async {
    final title = event.title.trim();
    if (title.isEmpty || state.isStarting) return;
    // An Undo after a rename would otherwise restore the old title.
    _clearedSnapshot = null;
    emit(state.copyWith(title: _truncateTitle(title)));
    // An empty conversation has no record yet; its first save carries the
    // title.
    if (state.messages.isNotEmpty) {
      await _persist();
    }
  }

  static String _truncateTitle(String text) {
    return text.length <= 60 ? text : '${text.substring(0, 60)}…';
  }

  Future<String?> _resolveSystemPrompt(String model) async {
    final resolve = resolveSystemPrompt;
    if (resolve == null) return null;
    try {
      return await resolve(model);
    } catch (_) {
      return null;
    }
  }

  /// Saves the current transcript, dropping empty assistant placeholders.
  ///
  /// Best-effort by design (D4): a persistence failure must not disturb the
  /// conversation that is already on screen.
  Future<void> _persist() async {
    final messages = [
      for (final message in state.messages)
        if (!_isEmptyPlaceholder(message)) message,
    ];
    if (messages.isEmpty) return;
    try {
      await saveSession(
        ChatSession(
          id: sessionId,
          model: state.selectedModel ?? '',
          title: state.title,
          messages: messages,
          createdAt: _sessionCreatedAt,
          updatedAt: clock.now(),
          serverUrl: _serverUrl,
        ),
      );
    } catch (_) {
      // The conversation stays live in memory even if storage fails.
    }
  }

  static bool _isEmptyPlaceholder(Message message) {
    final hasToolCalls = message.toolCalls?.isNotEmpty ?? false;
    final hasThinking = message.thinking?.isNotEmpty ?? false;
    return message.content.isEmpty && !hasToolCalls && !hasThinking;
  }

  ChatState _applyUpdate(ChatUpdate update, {required String requestedModel}) {
    final next = _applyTranscriptUpdate(update);
    if (update.servedBy case final servedBy?
        when !_servedByNoteRaised && servedBy != requestedModel) {
      _servedByNoteRaised = true;
      _noteIsServedBy = true;
      final note = _servedByNote(requestedModel, servedBy);
      return next.copyWith(modelFallbackNote: Value(note));
    }
    return next;
  }

  ChatState _applyTranscriptUpdate(ChatUpdate update) {
    if (update.isError) {
      return state.copyWith(
        status: ChatConversationStatus.error,
        error: Value(update.error ?? 'The server returned an error.'),
      );
    }
    if (update.isComplete) {
      return state.copyWith(
        status: ChatConversationStatus.ready,
        messages: _withUsage(update.usage, update.totalUsage),
      );
    }
    if (update.type == ChatUpdateType.tool) {
      return _applyToolUpdate(update);
    }
    final chunk = update.content;
    final thinking = update.thinking;
    if ((chunk == null || chunk.isEmpty) &&
        (thinking == null || thinking.isEmpty)) {
      return state;
    }

    final messages = List<Message>.of(state.messages);
    if (messages.isEmpty || messages.last.role != Role.assistant) {
      messages.add(
        Message(role: Role.assistant, content: chunk ?? '', thinking: thinking),
      );
    } else {
      final last = messages.last;
      messages[messages.length - 1] = last.copyWith(
        content: chunk == null || chunk.isEmpty
            ? last.content
            : last.content + chunk,
        thinking: thinking == null || thinking.isEmpty
            ? const Unchanged()
            : Value((last.thinking ?? '') + thinking),
      );
    }
    return state.copyWith(messages: messages);
  }

  /// The transcript with [usage] and [totalUsage] set on the last assistant
  /// message; tool messages may follow it.
  List<Message> _withUsage(TokenUsage? usage, TokenUsage? totalUsage) {
    if (usage == null && totalUsage == null) return state.messages;
    final messages = List<Message>.of(state.messages);
    final index = messages.lastIndexWhere((m) => m.role == Role.assistant);
    if (index == -1) return state.messages;
    messages[index] = messages[index].copyWith(
      usage: Value(usage),
      totalUsage: Value(totalUsage),
    );
    return messages;
  }

  /// Folds an executed tool call into the transcript: the call onto the
  /// assistant turn that issued it, the result as a following tool message.
  ChatState _applyToolUpdate(ChatUpdate update) {
    final callId = update.toolCallId;
    final name = update.toolName;
    if (callId == null || name == null) return state;

    final call = ToolCall(
      id: callId,
      name: name,
      arguments: update.toolArguments ?? '',
    );
    final messages = List<Message>.of(state.messages);
    if (messages.isNotEmpty && messages.last.role == Role.assistant) {
      final last = messages.last;
      messages[messages.length - 1] = last.copyWith(
        toolCalls: Value([...?last.toolCalls, call]),
      );
    } else {
      messages.add(
        Message(role: Role.assistant, content: '', toolCalls: [call]),
      );
    }
    if (update.toolResult case final result?) {
      messages.add(
        Message(
          role: Role.tool,
          content: result,
          toolResults: [
            ToolResult(
              toolCallId: callId,
              content: result,
              success: update.toolSuccess ?? true,
            ),
          ],
        ),
      );
    }
    return state.copyWith(messages: messages);
  }

  Future<void> _onModelSelected(
    ChatModelSelected event,
    Emitter<ChatState> emit,
  ) async {
    final clearsServedByNote = _noteIsServedBy;
    _noteIsServedBy = false;
    emit(
      state.copyWith(
        selectedModel: Value(event.modelName),
        modelFallbackNote: clearsServedByNote
            ? const Value(null)
            : const Unchanged(),
      ),
    );
    // A conversation with no messages yet has no storage record to update;
    // its first save carries the selection.
    if (state.messages.isNotEmpty) {
      await _persist();
    }
    try {
      await selectModel(event.modelName);
    } catch (error) {
      emit(state.copyWith(error: Value(describeBackendError(error))));
    }
  }

  void _onModelFallbackNoteDismissed(
    ChatModelFallbackNoteDismissed event,
    Emitter<ChatState> emit,
  ) {
    _noteIsServedBy = false;
    emit(state.copyWith(modelFallbackNote: const Value(null)));
  }

  void _onErrorDismissed(ChatErrorDismissed event, Emitter<ChatState> emit) {
    emit(
      state.copyWith(
        status: ChatConversationStatus.ready,
        error: const Value(null),
      ),
    );
  }

  /// Prefers [storedModel] when the server still reports it; otherwise
  /// falls back to the first available model.
  static String? _resolveSelection(
    List<OllamaModel> models,
    String? storedModel,
  ) {
    if (models.isEmpty) return null;
    if (storedModel != null &&
        models.any((model) => model.name == storedModel)) {
      return storedModel;
    }
    return models.first.name;
  }

  static String _fallbackNote(String unavailable, String replacement) {
    return '"$unavailable" is no longer available on this server. '
        'Using "$replacement" instead.';
  }

  static String _servedByNote(String requested, String servedBy) {
    return 'The server answered with "$servedBy" instead of "$requested". '
        'The reply may not come from the model you chose.';
  }
}
