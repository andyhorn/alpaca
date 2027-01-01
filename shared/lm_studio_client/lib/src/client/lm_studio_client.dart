import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../dto/dtos.dart';
import '../errors/errors.dart';

/// A minimal HTTP client for LM Studio.
///
/// Model listing, loading, unloading, downloading and deletion use the
/// native `/api/v1` API.
///
/// [baseUrl] is the origin of the server, e.g. `http://bigmac.local:1234`.
///
/// Supply [client] to override the underlying [http.Client] (used in tests);
/// otherwise a default client is created.
class LmStudioClient {
  LmStudioClient(
    this.baseUrl, {
    this.tokenProvider,
    http.Client? client,
    this.requestTimeout = defaultRequestTimeout,
    this.longTimeout = defaultLongTimeout,
  }) : _client = client ?? http.Client();

  /// How long one-shot requests wait for a response before giving up.
  static const Duration defaultRequestTimeout = Duration(seconds: 15);

  /// How long a model load may take. A cold model load can take far longer
  /// than a one-shot request.
  static const Duration defaultLongTimeout = Duration(minutes: 5);

  /// The origin of the LM Studio server.
  final Uri baseUrl;

  /// Supplies the API token. Called on every request, so a changed token
  /// applies to the next call. A null or empty result sends no credentials.
  final Future<String?> Function()? tokenProvider;

  /// Per-request deadline for [listModels], [unloadModel], [deleteModel]
  /// and [downloadStatus].
  final Duration requestTimeout;

  /// Deadline for [loadModel] and [downloadModel].
  final Duration longTimeout;

  final http.Client _client;

  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json',
  };

  /// Lists the language models on the server (`GET /api/v1/models`).
  ///
  /// Embedding models are dropped, because the app manages language models
  /// only. Loaded models come first, otherwise in the order the server
  /// returned them.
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

  /// Deletes a downloaded model (`DELETE /api/v1/models/{model}`).
  ///
  /// Removes the model's files and metadata from the server. A 404 means
  /// the model is already gone, so it is treated as success. Deleting a
  /// loaded model is refused by the server; the error surfaces as an
  /// [LmStudioApiException] with the server's message.
  Future<void> deleteModel(String model) async {
    final response = await _send(
      'DELETE',
      '/api/v1/models/${Uri.encodeComponent(model)}',
      timeout: requestTimeout,
    );
    if (response.statusCode == 404) return;
    _decodeSuccess(response);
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
      expectsJob: true,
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
      expectsJob: true,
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
    bool expectsJob = false,
  }) async {
    final abort = Completer<void>();
    try {
      final headers = await _headers(json: body != null);
      final request = http.AbortableRequest(
        method,
        _uri(path),
        abortTrigger: abort.future,
      )..headers.addAll(headers);
      if (body != null) request.body = body;
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
      if (response.statusCode == 401 ||
          response.statusCode == 403 ||
          _isAuthError(response, expectsJob: expectsJob)) {
        throw LmStudioAuthException(
          statusCode: response.statusCode,
          tokenSent: headers.containsKey('Authorization'),
        );
      }
      return response;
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
    );
  }

  LmStudioApiException _unexpectedShape({int statusCode = 200}) {
    return LmStudioApiException(
      'The server did not answer like LM Studio. Check that the server URL '
      'points at an LM Studio server.',
      statusCode: statusCode,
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

  /// LM Studio's auth failures carry `"code":"invalid_api_key"`; whatever
  /// the status, their text may echo part of the token, so it is never shown.
  /// A download job in a 200 from a download endpoint ([expectsJob]) is
  /// excluded, matching where [_parseJob] reads a job; the two must agree.
  /// Its error is assumed (unverified) to be about the download, and
  /// [DownloadJobDto.tryParse] drops the error's text.
  static bool _isAuthError(http.Response response, {required bool expectsJob}) {
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (!body.contains('invalid_api_key')) return false;
    final decoded = _tryDecode(body);
    final isJob =
        expectsJob &&
        response.statusCode == 200 &&
        DownloadJobDto.tryParse(decoded) != null;
    if (isJob) return false;
    return switch (decoded) {
      {'error': {'code': 'invalid_api_key'}} => true,
      _ => false,
    };
  }

  /// Reads the three error shapes: `{"error":"text"}`,
  /// `{"error":{"message":...}}`, and the form that adds a top-level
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
}
