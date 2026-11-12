import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// One hit returned by a [SearchProvider].
class SearchResult {
  const SearchResult({
    required this.title,
    required this.url,
    required this.snippet,
  });

  final String title;
  final String url;
  final String snippet;
}

/// A web search backend, such as Exa or Brave.
abstract interface class SearchProvider {
  /// Returns up to [count] results for [query].
  ///
  /// Throws a [SearchException] when the provider cannot answer.
  Future<List<SearchResult>> search(String query, {required int count});
}

/// A search provider failure whose [message] is safe to show the model.
class SearchException implements Exception {
  const SearchException(this.message);

  final String message;

  @override
  String toString() => 'SearchException: $message';
}

const Duration _searchTimeout = Duration(seconds: 15);

/// Awaits [pending], maps transport and HTTP failures to [SearchException],
/// and returns the decoded JSON body.
///
/// Messages never include request headers, so API keys cannot leak.
Future<Object?> decodeSearchResponse(
  Future<http.Response> pending, {
  required String providerName,
}) async {
  final http.Response response;
  try {
    response = await pending.timeout(_searchTimeout);
  } on TimeoutException {
    throw SearchException(
      '$providerName search timed out after ${_searchTimeout.inSeconds}s.',
    );
  } on Exception catch (error) {
    throw SearchException('$providerName search failed: $error');
  }
  final status = response.statusCode;
  if (status == 401 || status == 403) {
    throw SearchException(
      '$providerName rejected the API key (HTTP $status). '
      'Check the key in settings.',
    );
  }
  if (status == 429) {
    throw SearchException('$providerName rate limit reached (HTTP 429).');
  }
  if (status < 200 || status >= 300) {
    throw SearchException('$providerName responded with HTTP $status.');
  }
  try {
    return jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
  } on FormatException {
    throw SearchException('$providerName returned malformed JSON.');
  }
}
