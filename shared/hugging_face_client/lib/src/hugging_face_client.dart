import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'hugging_face_dto.dart';
import 'hugging_face_exception.dart';

/// A minimal read-only client for the public Hugging Face Hub API.
///
/// It needs no token: search and file listing are public. The Hub answers
/// with `Access-Control-Allow-Origin`, so it works from web builds without
/// a proxy.
class HuggingFaceClient {
  HuggingFaceClient({
    Uri? baseUrl,
    http.Client? client,
    this.requestTimeout = defaultRequestTimeout,
  }) : baseUrl = baseUrl ?? defaultBaseUrl,
       _client = client ?? http.Client();

  static final Uri defaultBaseUrl = Uri.parse('https://huggingface.co');

  static const Duration defaultRequestTimeout = Duration(seconds: 15);

  final Uri baseUrl;
  final Duration requestTimeout;
  final http.Client _client;

  /// Searches GGUF model repositories matching [query], most downloaded
  /// first (`GET /api/models?search=…&filter=gguf`).
  Future<List<HfModelDto>> searchModels(String query, {int limit = 30}) async {
    final json = await _getJson('/api/models', {
      'search': query,
      'filter': 'gguf',
      'sort': 'downloads',
      'direction': '-1',
      'limit': '$limit',
    });
    if (json is! List) throw _unexpectedShape();
    return _parse(() => [
      for (final entry in json)
        HfModelDto.fromJson(entry as Map<String, dynamic>),
    ]);
  }

  /// Lists every file in [repoId]'s main branch, including files in
  /// subfolders (`GET /api/models/{id}/tree/main?recursive=true`).
  Future<List<HfFileDto>> listFiles(String repoId) async {
    final json = await _getJson('/api/models/$repoId/tree/main', {
      'recursive': 'true',
    });
    if (json is! List) throw _unexpectedShape();
    return _parse(() => [
      for (final entry in json)
        HfFileDto.fromJson(entry as Map<String, dynamic>),
    ]);
  }

  /// Releases the underlying HTTP client.
  void close() => _client.close();

  Future<Object?> _getJson(String path, Map<String, String> query) async {
    final uri = baseUrl.replace(path: path, queryParameters: query);
    http.Response response;
    try {
      response = await _client.get(uri).timeout(requestTimeout);
    } on TimeoutException catch (error) {
      throw HuggingFaceNetworkException(
        'Hugging Face did not respond within ${requestTimeout.inSeconds}s.',
        cause: error,
      );
    } catch (error) {
      throw HuggingFaceNetworkException(
        'Failed to reach Hugging Face.',
        cause: error,
      );
    }
    if (response.statusCode != 200) {
      throw HuggingFaceApiException(
        _errorText(response.body) ??
            'Hugging Face returned status ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
    } on FormatException {
      throw _unexpectedShape();
    }
  }

  T _parse<T>(T Function() parse) {
    try {
      return parse();
    } on TypeError {
      throw _unexpectedShape();
    }
  }

  static HuggingFaceApiException _unexpectedShape() =>
      const HuggingFaceApiException(
        'Unexpected response from Hugging Face.',
        statusCode: 200,
      );

  /// Hub errors look like `{"error":"Repository not found"}`.
  static String? _errorText(String body) {
    try {
      if (jsonDecode(body) case {'error': final String text}
          when text.isNotEmpty) {
        return text;
      }
    } on FormatException {
      // Fall back to the status code.
    }
    return null;
  }
}
