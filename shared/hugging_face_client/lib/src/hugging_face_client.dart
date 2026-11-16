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
    final (json, _) = await _getJson(
      _uri('/api/models', {
        'search': query,
        'filter': 'gguf',
        'sort': 'downloads',
        'direction': '-1',
        'limit': '$limit',
      }),
    );
    if (json is! List) throw _unexpectedShape();
    return _parse(
      () => [
        for (final entry in json)
          HfModelDto.fromJson(entry as Map<String, dynamic>),
      ],
    );
  }

  /// Lists every file in [repoId]'s main branch, including files in
  /// subfolders (`GET /api/models/{id}/tree/main?recursive=true`).
  ///
  /// The Hub pages long listings and links the next page in a `Link`
  /// header with `rel="next"`; every page is fetched. A page holds hundreds
  /// of entries, so [maxPages] only guards against a cursor that never
  /// ends; reaching it is an error rather than a silently short list.
  Future<List<HfFileDto>> listFiles(String repoId, {int maxPages = 20}) async {
    final files = <HfFileDto>[];
    Uri? next = _uri('/api/models/$repoId/tree/main', {'recursive': 'true'});
    for (var page = 0; next != null && page < maxPages; page++) {
      final (json, nextPage) = await _getJson(next);
      if (json is! List) throw _unexpectedShape();
      files.addAll(
        _parse(
          () => [
            for (final entry in json)
              HfFileDto.fromJson(entry as Map<String, dynamic>),
          ],
        ),
      );
      next = nextPage;
    }
    if (next != null) {
      throw HuggingFaceApiException(
        'The file list of $repoId is longer than Alpaca reads '
        '($maxPages pages).',
      );
    }
    return files;
  }

  /// Releases the underlying HTTP client.
  void close() => _client.close();

  Uri _uri(String path, Map<String, String> query) =>
      baseUrl.replace(path: path, queryParameters: query);

  /// The decoded body, and the next page from the `Link` header, if any.
  Future<(Object?, Uri?)> _getJson(Uri uri) async {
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
      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      return (jsonDecode(body), _nextPage(response.headers['link']));
    } on FormatException {
      throw _unexpectedShape();
    }
  }

  static final _nextLink = RegExp(r'<([^>]+)>\s*;\s*rel="?next"?');

  /// Reads the `rel="next"` target from a `Link` header.
  static Uri? _nextPage(String? link) {
    if (link == null) return null;
    final target = _nextLink.firstMatch(link)?.group(1);
    return target == null ? null : Uri.tryParse(target);
  }

  /// A wrong field type throws [TypeError]; a malformed date from the
  /// generated `fromJson` throws [FormatException]. Both mean the Hub sent
  /// something unexpected.
  T _parse<T>(T Function() parse) {
    try {
      return parse();
    } on TypeError {
      throw _unexpectedShape();
    } on FormatException {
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
