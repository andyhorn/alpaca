import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../dto/dtos.dart';
import '../errors/errors.dart';

/// A minimal HTTP client for the Ollama REST API.
///
/// [baseUrl] is the origin of the Ollama server, e.g. `http://localhost:11434`.
///
/// Supply [client] to override the underlying [http.Client] (used in tests);
/// otherwise a default client is created.
class OllamaClient {
  OllamaClient(
    this.baseUrl, {
    http.Client? client,
    this.requestTimeout = defaultRequestTimeout,
    this.firstChunkTimeout = defaultFirstChunkTimeout,
  }) : _client = client ?? http.Client();

  /// How long one-shot requests wait for a response before giving up.
  static const Duration defaultRequestTimeout = Duration(seconds: 15);

  /// How long streaming requests wait for their first chunk before giving
  /// up. Generously longer than [defaultRequestTimeout] because Ollama sends
  /// nothing until a cold model finishes loading into memory.
  static const Duration defaultFirstChunkTimeout = Duration(minutes: 2);

  /// The origin of the Ollama server.
  final Uri baseUrl;

  /// Per-request deadline for one-shot calls ([listModels], [deleteModel]).
  /// A timed-out request surfaces as [OllamaNetworkException].
  final Duration requestTimeout;

  /// Deadline for streaming calls to produce their first chunk ([chat],
  /// [generate], [pullModel]). Once the first chunk arrives the deadline no
  /// longer applies, so streams with slow chunks are unaffected.
  final Duration firstChunkTimeout;

  final http.Client _client;

  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json',
  };

  /// Lists the models on the server (`GET /api/tags`).
  Future<List<OllamaModelDto>> listModels() async {
    final response = await _guard(() => _client.get(_uri('/api/tags')));
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final models = decoded['models'] as List<dynamic>? ?? const <dynamic>[];
    return models
        .map((model) => OllamaModelDto.fromJson(model as Map<String, dynamic>))
        .toList();
  }

  /// Lists the models loaded in memory (`GET /api/ps`).
  Future<List<RunningModelDto>> ps() async {
    final response = await _guard(() => _client.get(_uri('/api/ps')));
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final models = decoded['models'] as List<dynamic>? ?? const <dynamic>[];
    return models
        .map((model) => RunningModelDto.fromJson(model as Map<String, dynamic>))
        .toList();
  }

  /// Returns the server's version (`GET /api/version`).
  ///
  /// A lightweight reachability check: it answers quickly on a healthy
  /// server and surfaces [OllamaApiException] (bad status) or
  /// [OllamaNetworkException] (unreachable / timed out) otherwise.
  Future<OllamaVersionDto> getVersion() async {
    final response = await _guard(() => _client.get(_uri('/api/version')));
    _ensureSuccess(response);
    return _parseVersion(response.body);
  }

  /// Other servers can answer `/api/version` with 200 and no version: LM
  /// Studio sends `{"error":...}` there.
  OllamaVersionDto _parseVersion(String body) {
    final decoded = _tryDecode(body);
    if (decoded
        case {'version': final String version} &&
            final Map<String, dynamic> json
        when version.isNotEmpty) {
      return OllamaVersionDto.fromJson(json);
    }
    throw const OllamaApiException(
      'The server did not answer like Ollama. It may be a different kind of '
      'server, such as LM Studio.',
      statusCode: 200,
    );
  }

  Object? _tryDecode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  /// Deletes a model from the server (`DELETE /api/delete`).
  ///
  /// Current Ollama builds reject `POST /api/delete` with 405; the `DELETE`
  /// method is the documented one.
  Future<void> deleteModel(String model) async {
    final response = await _guard(
      () => _client.delete(
        _uri('/api/delete'),
        headers: _jsonHeaders,
        body: jsonEncode(DeleteModelRequestDto(model: model).toJson()),
      ),
    );
    _ensureSuccess(response);
  }

  /// Downloads a model from the registry (`POST /api/pull`).
  ///
  /// Emits [PullProgressDto] events and completes when the pull succeeds.
  /// Cancelling the returned stream aborts the download and releases the
  /// connection.
  Stream<PullProgressDto> pullModel(String model) {
    final request = PullRequestDto(model: model);
    return _firstEventTimeout(
      _streamNdjson('/api/pull', jsonEncode(request.toJson()), (json) {
        final progress = PullProgressDto.fromJson(json);
        if (progress.error case final error?) {
          throw OllamaApiException(error);
        }
        return progress;
      }),
      firstChunkTimeout,
    );
  }

  /// Sends a chat completion (`POST /api/chat`), streaming chunks.
  ///
  /// Cancelling the returned stream aborts the request.
  Stream<ChatChunkDto> chat({
    required String model,
    required List<ChatMessageDto> messages,
    List<ToolDto>? tools,
  }) {
    final request = ChatRequestDto(
      model: model,
      messages: messages,
      tools: tools,
    );
    return _firstEventTimeout(
      _streamNdjson(
        '/api/chat',
        jsonEncode(request.toJson()),
        ChatChunkDto.fromJson,
      ),
      firstChunkTimeout,
    );
  }

  /// Sends a text generation request (`POST /api/generate`), streaming chunks.
  ///
  /// Cancelling the returned stream aborts the request.
  Stream<GenerateChunkDto> generate({
    required String model,
    required String prompt,
    List<String>? images,
  }) {
    final request = GenerateRequestDto(
      model: model,
      prompt: prompt,
      images: images,
    );
    return _firstEventTimeout(
      _streamNdjson(
        '/api/generate',
        jsonEncode(request.toJson()),
        GenerateChunkDto.fromJson,
      ),
      firstChunkTimeout,
    );
  }

  Uri _uri(String path) {
    var basePath = baseUrl.path;
    if (basePath.endsWith('/')) {
      basePath = basePath.substring(0, basePath.length - 1);
    }
    return baseUrl.replace(path: '$basePath$path');
  }

  /// Sends a non-streaming request, wrapping transport failures in
  /// [OllamaNetworkException].
  Future<http.Response> _guard(Future<http.Response> Function() send) async {
    try {
      return await send().timeout(requestTimeout);
    } on TimeoutException catch (error) {
      throw _timeoutException(error);
    } on OllamaException {
      rethrow;
    } catch (error) {
      throw OllamaNetworkException(
        'Failed to reach Ollama server at $baseUrl',
        cause: error,
      );
    }
  }

  OllamaNetworkException _timeoutException([Object? cause]) {
    return OllamaNetworkException(
      'Ollama server at $baseUrl did not respond within '
      '${requestTimeout.inSeconds}s.',
      cause: cause,
    );
  }

  /// Times out a stream that produces no first event within [timeout].
  ///
  /// Once the first event arrives the deadline no longer applies, so streams
  /// with slow chunks are unaffected. Timing out cancels the underlying
  /// subscription, aborting the HTTP request.
  Stream<T> _firstEventTimeout<T>(Stream<T> source, Duration timeout) {
    late StreamController<T> controller;
    Timer? timer;
    StreamSubscription<T>? subscription;

    controller = StreamController<T>(
      sync: true,
      onListen: () {
        timer = Timer(timeout, () {
          timer = null;
          unawaited(subscription?.cancel());
          controller
            ..addError(_timeoutException())
            ..close();
        });
        subscription = source.listen(
          (event) {
            timer?.cancel();
            timer = null;
            controller.add(event);
          },
          onError: (Object error) {
            timer?.cancel();
            timer = null;
            controller.addError(error);
          },
          onDone: () {
            timer?.cancel();
            timer = null;
            unawaited(controller.close());
          },
        );
      },
      onPause: () => subscription?.pause(),
      onResume: () => subscription?.resume(),
      onCancel: () {
        timer?.cancel();
        timer = null;
        return subscription?.cancel();
      },
    );
    return controller.stream;
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode == 200) return;
    throw OllamaApiException(
      _errorText(response.body) ??
          'Request failed with status ${response.statusCode}.',
      statusCode: response.statusCode,
    );
  }

  /// Runs an NDJSON-streaming endpoint.
  ///
  /// The stream completes when the server closes the response. Cancelling the
  /// returned stream aborts the HTTP request (releasing the connection) both
  /// before and during streaming.
  Stream<T> _streamNdjson<T>(
    String path,
    String body,
    T Function(Map<String, dynamic>) transform,
  ) {
    final controller = StreamController<T>();
    final abortTrigger = Completer<void>();
    StreamSubscription<String>? linesSubscription;
    var done = false;

    controller.onCancel = () {
      done = true;
      if (!abortTrigger.isCompleted) abortTrigger.complete();
      linesSubscription?.cancel();
      unawaited(controller.close());
    };

    void finish([Object? error]) {
      if (done) return;
      done = true;
      if (error != null) {
        try {
          controller.addError(error);
        } on StateError {
          // The stream was cancelled meanwhile; nothing left to report.
        }
      }
      unawaited(controller.close());
    }

    unawaited(
      _runNdjsonStream(
        controller,
        path,
        body,
        transform,
        abortTrigger.future,
        (lines) {
          linesSubscription = lines;
        },
        finish,
        () => done,
      ),
    );

    return controller.stream;
  }

  Future<void> _runNdjsonStream<T>(
    StreamController<T> controller,
    String path,
    String body,
    T Function(Map<String, dynamic>) transform,
    Future<void> abortTrigger,
    void Function(StreamSubscription<String>) track,
    void Function([Object? error]) finish,
    bool Function() isDone,
  ) async {
    final request =
        http.AbortableRequest('POST', _uri(path), abortTrigger: abortTrigger)
          ..headers.addAll(_jsonHeaders)
          ..body = body;

    http.StreamedResponse streamedResponse;
    try {
      streamedResponse = await _client.send(request);
    } catch (error) {
      finish(_asNetworkException(error));
      return;
    }

    if (streamedResponse.statusCode != 200) {
      final message = await _errorMessage(streamedResponse);
      finish(
        OllamaApiException(message, statusCode: streamedResponse.statusCode),
      );
      return;
    }

    final lines = streamedResponse.stream
        .transform(const Utf8Decoder())
        .transform(const LineSplitter());
    track(
      lines.listen(
        (line) {
          if (isDone()) return;
          final trimmed = line.trim();
          if (trimmed.isEmpty) return;
          try {
            final event = jsonDecode(trimmed) as Map<String, dynamic>;
            controller.add(transform(event));
          } on OllamaException catch (error) {
            finish(error);
          } on FormatException {
            finish(
              const OllamaApiException(
                'Malformed response from Ollama server.',
              ),
            );
          }
        },
        onError: (Object error) {
          finish(_asNetworkException(error));
        },
        onDone: () => finish(),
      ),
    );
  }

  OllamaException _asNetworkException(Object error) {
    if (error is OllamaException) return error;
    return OllamaNetworkException(
      'Failed to reach Ollama server at $baseUrl',
      cause: error,
    );
  }

  Future<String> _errorMessage(http.StreamedResponse response) async {
    String? text;
    try {
      // Reading the body to completion also releases the connection.
      text = _errorText(await response.stream.bytesToString());
    } catch (_) {
      // Ignore body-reading failures; the status code is enough.
    }
    return text ?? 'Request failed with status ${response.statusCode}.';
  }

  static String? _errorText(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> && decoded['error'] is String) {
        return decoded['error'] as String;
      }
    } on FormatException {
      // Not JSON; no structured error message.
    }
    return null;
  }
}
