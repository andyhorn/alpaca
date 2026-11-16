import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../dto/dtos.dart';
import '../errors/errors.dart';
import 'sse_parser.dart';

/// A minimal HTTP client for LM Studio.
///
/// Model listing, loading and unloading use the native `/api/v1` API; chat
/// uses the OpenAI-compatible `/v1/chat/completions` endpoint.
///
/// [baseUrl] is the origin of the server, e.g. `http://localhost:1234`.
///
/// Supply [client] to override the underlying [http.Client] (used in tests);
/// otherwise a default client is created.
class LmStudioClient {
  LmStudioClient(
    this.baseUrl, {
    this.tokenProvider,
    this.unreachableHint,
    http.Client? client,
    this.requestTimeout = defaultRequestTimeout,
    this.longTimeout = defaultLongTimeout,
  }) : _client = client ?? http.Client();

  /// How long one-shot requests wait for a response before giving up.
  static const Duration defaultRequestTimeout = Duration(seconds: 15);

  /// How long a model load, or the first chunk of a chat, may take. A cold
  /// model load can take far longer than a one-shot request.
  static const Duration defaultLongTimeout = Duration(minutes: 5);

  /// The origin of the LM Studio server.
  final Uri baseUrl;

  /// Supplies the API token. Called on every request, so a changed token
  /// applies to the next call. A null or empty result sends no credentials.
  final Future<String?> Function()? tokenProvider;

  /// Advice appended to the message and guidance of every
  /// [LmStudioNetworkException], such as turning on CORS on web.
  final String? unreachableHint;

  /// Per-request deadline for [listModels], [unloadModel] and
  /// [downloadStatus].
  final Duration requestTimeout;

  /// Deadline for [loadModel] and [downloadModel], and for [chat] to
  /// produce its first event.
  final Duration longTimeout;

  final http.Client _client;

  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json',
  };

  /// Lists the language models on the server (`GET /api/v1/models`).
  ///
  /// Embedding models are dropped, because they cannot chat. Loaded models
  /// come first, otherwise in the order the server returned them.
  Future<List<LmStudioModelDto>> listModels() async {
    final response = await _send(
      'GET',
      '/api/v1/models',
      timeout: requestTimeout,
    );
    if (response.statusCode == 404) throw _unexpectedShape(statusCode: 404);
    final json = _decodeSuccess(response);
    if (json case {'models': final List<dynamic> models}) {
      final parsed = _parseModels(models);
      final languageModels = parsed.where((model) => model.type == 'llm');
      final loaded = languageModels.where((model) => model.isLoaded);
      final unloaded = languageModels.where((model) => !model.isLoaded);
      return [...loaded, ...unloaded];
    }
    throw _unexpectedShape();
  }

  /// Loads a model (`POST /api/v1/models/load`).
  ///
  /// Loading an already loaded key creates a second instance. Waits up to
  /// [longTimeout].
  Future<LoadModelResponseDto> loadModel(
    String model, {
    int? contextLength,
  }) async {
    final request = LoadModelRequestDto(
      model: model,
      contextLength: contextLength,
    );
    final response = await _send(
      'POST',
      '/api/v1/models/load',
      body: jsonEncode(request.toJson()),
      timeout: longTimeout,
    );
    final json = _decodeSuccess(response);
    if (json case {'instance_id': String _} && final Map<String, dynamic> map) {
      return _parseResponse(() => LoadModelResponseDto.fromJson(map));
    }
    throw _unexpectedShape();
  }

  /// Unloads one model instance (`POST /api/v1/models/unload`).
  Future<UnloadModelResponseDto> unloadModel(String instanceId) async {
    final request = UnloadModelRequestDto(instanceId: instanceId);
    final response = await _send(
      'POST',
      '/api/v1/models/unload',
      body: jsonEncode(request.toJson()),
      timeout: requestTimeout,
    );
    final json = _decodeSuccess(response);
    if (json case {'instance_id': String _} && final Map<String, dynamic> map) {
      return _parseResponse(() => UnloadModelResponseDto.fromJson(map));
    }
    throw _unexpectedShape();
  }

  /// Starts downloading a model (`POST /api/v1/models/download`).
  ///
  /// [model] is an LM Studio catalog id or a Hugging Face URL; [quantization]
  /// only applies to the latter. The download runs on the server as a job:
  /// poll it with [downloadStatus]. When the model is already on disk the
  /// returned job is already completed and may carry no id.
  ///
  /// Waits up to [longTimeout]: for a Hugging Face URL the server may look
  /// the repo up before it answers, and giving up early would leave a job
  /// running that the caller has no id for.
  Future<DownloadJobDto> downloadModel(
    String model, {
    String? quantization,
  }) async {
    final request = DownloadModelRequestDto(
      model: model,
      quantization: quantization,
    );
    final response = await _send(
      'POST',
      '/api/v1/models/download',
      body: jsonEncode(request.toJson()),
      timeout: longTimeout,
    );
    return _parseJob(
      response,
      notFound: () => LmStudioApiException(
        // A newer server answers 404 with an error body for an unknown
        // quantization; with no body, assume a server before 0.4, which has
        // no download endpoint.
        _errorText(response.body) ??
            'This LM Studio server cannot download models. Update LM Studio '
                'to 0.4 or later.',
        statusCode: 404,
      ),
    );
  }

  /// Reads a download job's progress
  /// (`GET /api/v1/models/download/status/{job_id}`).
  Future<DownloadJobDto> downloadStatus(String jobId) async {
    final response = await _send(
      'GET',
      '/api/v1/models/download/status/${Uri.encodeComponent(jobId)}',
      timeout: requestTimeout,
    );
    return _parseJob(
      response,
      notFound: () => LmStudioApiException(
        _errorText(response.body) ??
            'LM Studio no longer knows this download. It may have finished '
                'or been removed; refresh the model list.',
        statusCode: 404,
      ),
    );
  }

  /// [notFound] builds the error for a 404, which means different things
  /// for starting a download and for checking one.
  DownloadJobDto _parseJob(
    http.Response response, {
    required LmStudioApiException Function() notFound,
  }) {
    if (response.statusCode == 404) throw notFound();
    // A failed job carries an `error` field too, so a 200 body with a status
    // is read as a job before the generic error check runs.
    if (response.statusCode == 200) {
      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      if (DownloadJobDto.tryParse(_tryDecode(body)) case final job?) {
        return job;
      }
    }
    _decodeSuccess(response);
    throw _unexpectedShape();
  }

  /// Sends a chat completion (`POST /v1/chat/completions`), streaming updates.
  ///
  /// Tool call fragments are assembled by `index` and emitted whole on the
  /// update that carries the finish reason. A failure after the 200 status,
  /// such as an `event: error`, surfaces as [LmStudioApiException].
  ///
  /// Cancelling the returned stream aborts the request.
  Stream<LmStudioChatEvent> chat({
    required String model,
    required List<ChatMessageDto> messages,
    List<ToolDto>? tools,
  }) {
    final request = ChatRequestDto(
      model: model,
      messages: messages,
      streamOptions: const StreamOptionsDto(),
      tools: tools,
    );
    return _streamChat(jsonEncode(request.toJson()));
  }

  /// Releases the underlying HTTP client. Call it on a client built for one
  /// operation; the client cannot be used afterwards.
  void close() => _client.close();

  Uri _uri(String path) {
    var basePath = baseUrl.path;
    if (basePath.endsWith('/')) {
      basePath = basePath.substring(0, basePath.length - 1);
    }
    return baseUrl.replace(path: '$basePath$path');
  }

  Future<Map<String, String>> _headers({bool json = false}) async {
    final token = await tokenProvider?.call();
    return {
      if (json) ..._jsonHeaders,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> _send(
    String method,
    String path, {
    required Duration timeout,
    String? body,
  }) async {
    final abort = Completer<void>();
    try {
      final request = http.AbortableRequest(
        method,
        _uri(path),
        abortTrigger: abort.future,
      )..headers.addAll(await _headers(json: body != null));
      if (body != null) request.body = body;
      return await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on TimeoutException catch (error) {
      if (!abort.isCompleted) abort.complete();
      throw _timeoutException(timeout, error);
    } on LmStudioException {
      rethrow;
    } catch (error) {
      throw _unreachable(error);
    }
  }

  LmStudioNetworkException _unreachable(Object cause) {
    return LmStudioNetworkException(
      'Failed to reach LM Studio server at $baseUrl.',
      cause: cause,
      hint: unreachableHint,
    );
  }

  LmStudioNetworkException _timeoutException(
    Duration timeout, [
    Object? cause,
  ]) {
    return LmStudioNetworkException(
      'LM Studio server at $baseUrl did not respond within '
      '${timeout.inSeconds}s.',
      cause: cause,
      hint: unreachableHint,
    );
  }

  LmStudioApiException _unexpectedShape({int statusCode = 200}) {
    return LmStudioApiException(
      'The server did not answer like LM Studio. Check that the server URL '
      'points at an LM Studio server.',
      statusCode: statusCode,
    );
  }

  LmStudioApiException _endedEarly() {
    return const LmStudioApiException(
      'The response from the LM Studio server ended early. The answer may be '
      'cut off.',
      statusCode: 200,
    );
  }

  LmStudioApiException _malformedChunk() {
    return const LmStudioApiException(
      'Malformed response from LM Studio server.',
      statusCode: 200,
    );
  }

  /// A 200 can still carry an error: LM Studio answers unknown `/api/...`
  /// routes that way.
  Object? _decodeSuccess(http.Response response) {
    if (response.statusCode != 200) {
      throw LmStudioApiException(
        _errorText(response.body) ??
            'Request failed with status ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    final decoded = _tryDecode(body);
    if (decoded is Map<String, dynamic> && decoded.containsKey('error')) {
      throw LmStudioApiException(
        _errorText(body) ?? 'The server reported an error.',
        statusCode: 200,
      );
    }
    return decoded;
  }

  List<LmStudioModelDto> _parseModels(List<dynamic> models) {
    return _parseResponse(
      () => [
        for (final model in models)
          LmStudioModelDto.fromJson(model as Map<String, dynamic>),
      ],
    );
  }

  T _parseResponse<T>(T Function() parse) {
    try {
      return parse();
    } on TypeError {
      throw _unexpectedShape();
    }
  }

  static Object? _tryDecode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  /// Reads the three error shapes: `{"error":"text"}`,
  /// `{"error":{"message":...}}`, and the SSE form that adds a top-level
  /// `message`.
  static String? _errorText(String body) {
    final decoded = _tryDecode(body);
    if (decoded is! Map<String, dynamic>) return null;
    return switch (decoded) {
      {'error': final String text} when text.isNotEmpty => text,
      {'error': {'message': final String text}} when text.isNotEmpty => text,
      {'message': final String text} when text.isNotEmpty => text,
      _ => null,
    };
  }

  Stream<LmStudioChatEvent> _streamChat(String body) {
    final controller = StreamController<LmStudioChatEvent>();
    final abortTrigger = Completer<void>();
    final assembler = _ToolCallAssembler();
    StreamSubscription<SseEvent>? subscription;
    Timer? firstEventTimer;
    var done = false;
    var sawEvent = false;
    var sawFinishReason = false;

    void abort() {
      if (!abortTrigger.isCompleted) abortTrigger.complete();
      firstEventTimer?.cancel();
      firstEventTimer = null;
      unawaited(subscription?.cancel());
    }

    controller.onCancel = () {
      done = true;
      abort();
      unawaited(controller.close());
    };

    void finish([Object? error]) {
      if (done) return;
      done = true;
      abort();
      if (error != null) controller.addError(error);
      unawaited(controller.close());
    }

    void handle(SseEvent event) {
      if (done) return;
      sawEvent = true;
      firstEventTimer?.cancel();
      firstEventTimer = null;
      try {
        final updates = _chatUpdates(event, assembler);
        if (updates == null) {
          finish();
          return;
        }
        for (final update in updates) {
          if (update.finishReason != null) sawFinishReason = true;
          controller.add(update);
        }
      } on LmStudioException catch (error) {
        finish(error);
      } on FormatException {
        finish(_malformedChunk());
      } on TypeError {
        finish(_malformedChunk());
      }
    }

    firstEventTimer = Timer(longTimeout, () {
      firstEventTimer = null;
      finish(_timeoutException(longTimeout));
    });

    unawaited(
      _runChat(
        body,
        abortTrigger.future,
        onResponse: (events) {
          subscription = events.listen(
            handle,
            onError: (Object error) => finish(_asException(error)),
            onDone: () {
              if (!sawEvent) return finish(_unexpectedShape());
              finish(sawFinishReason ? null : _endedEarly());
            },
          );
          if (done) unawaited(subscription?.cancel());
        },
        onError: finish,
        isDone: () => done,
      ),
    );

    return controller.stream;
  }

  Future<void> _runChat(
    String body,
    Future<void> abortTrigger, {
    required void Function(Stream<SseEvent> events) onResponse,
    required void Function(Object error) onError,
    required bool Function() isDone,
  }) async {
    http.StreamedResponse response;
    try {
      final headers = await _headers(json: true);
      if (isDone()) return;
      final request =
          http.AbortableRequest(
              'POST',
              _uri('/v1/chat/completions'),
              abortTrigger: abortTrigger,
            )
            ..headers.addAll(headers)
            ..body = body;
      response = await _client.send(request);
    } catch (error) {
      onError(_asException(error));
      return;
    }

    if (response.statusCode != 200) {
      final message = await _errorMessage(response);
      onError(LmStudioApiException(message, statusCode: response.statusCode));
      return;
    }

    onResponse(SseParser().bind(response.stream));
  }

  LmStudioException _asException(Object error) {
    if (error is LmStudioException) return error;
    return _unreachable(error);
  }

  Future<String> _errorMessage(http.StreamedResponse response) async {
    String? text;
    try {
      text = _errorText(await response.stream.bytesToString());
    } catch (_) {
      // The status code is enough when the body cannot be read.
    }
    return text ?? 'Request failed with status ${response.statusCode}.';
  }

  /// Turns one SSE event into chat updates, or null when the stream is over.
  List<LmStudioChatEvent>? _chatUpdates(
    SseEvent event,
    _ToolCallAssembler assembler,
  ) {
    if (event.event == 'error') {
      throw LmStudioApiException(
        _errorText(event.data) ?? 'The server reported an error.',
        statusCode: 200,
      );
    }
    final data = event.data.trim();
    if (data == '[DONE]') return null;
    if (data.isEmpty) return const [];

    final json = jsonDecode(data);
    if (json is! Map<String, dynamic>) throw const FormatException();
    if (json.containsKey('error')) {
      throw LmStudioApiException(
        _errorText(data) ?? 'The server reported an error.',
        statusCode: 200,
      );
    }

    final model = json['model'] as String?;
    final usage = switch (json['usage']) {
      final Map<String, dynamic> usage => UsageDto.fromJson(usage),
      _ => null,
    };
    final choices = json['choices'] as List<dynamic>? ?? const [];
    if (choices.isEmpty) {
      return usage == null
          ? const []
          : [LmStudioChatEvent(model: model, usage: usage)];
    }

    final choice = choices.first as Map<String, dynamic>;
    final delta = choice['delta'] as Map<String, dynamic>? ?? const {};
    final content = delta['content'] as String?;
    final reasoning = delta['reasoning_content'] as String?;
    assembler.add(delta['tool_calls'] as List<dynamic>?);

    final updates = <LmStudioChatEvent>[];
    final hasText =
        (content?.isNotEmpty ?? false) || (reasoning?.isNotEmpty ?? false);
    if (hasText) {
      updates.add(
        LmStudioChatEvent(
          model: model,
          content: content?.isEmpty ?? true ? null : content,
          reasoning: reasoning?.isEmpty ?? true ? null : reasoning,
        ),
      );
    }

    if (choice['finish_reason'] case final String finishReason) {
      updates.add(
        LmStudioChatEvent(
          model: model,
          toolCalls: assembler.flush(),
          finishReason: finishReason,
          usage: usage,
        ),
      );
    } else if (usage != null) {
      updates.add(LmStudioChatEvent(model: model, usage: usage));
    }
    return updates;
  }
}

/// Joins streamed tool call fragments, keyed by their `index`.
class _ToolCallAssembler {
  final Map<int, _PartialToolCall> _calls = {};

  void add(List<dynamic>? fragments) {
    if (fragments == null) return;
    for (final fragment in fragments) {
      final map = fragment as Map<String, dynamic>;
      final index = map['index'] as int? ?? 0;
      final call = _calls.putIfAbsent(index, _PartialToolCall.new);
      if (map['id'] case final String id when id.isNotEmpty) call.id = id;
      if (map['function'] case final Map<String, dynamic> function) {
        if (function['name'] case final String name when name.isNotEmpty) {
          call.name = name;
        }
        if (function['arguments'] case final String arguments) {
          call.arguments.write(arguments);
        }
      }
    }
  }

  List<ToolCallDto> flush() {
    final indexes = _calls.keys.toList()..sort();
    final calls = [for (final index in indexes) _calls[index]!.toDto()];
    _calls.clear();
    return calls;
  }
}

class _PartialToolCall {
  String? id;
  String name = '';
  final StringBuffer arguments = StringBuffer();

  ToolCallDto toDto() {
    return ToolCallDto(
      id: id,
      function: ToolCallFunctionDto(
        name: name,
        arguments: arguments.toString(),
      ),
    );
  }
}
