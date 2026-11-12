import 'dart:convert';

import 'package:chat_data/src/tools/search_provider.dart';
import 'package:http/http.dart' as http;

/// Searches the web through the Exa API using the user's own key.
class ExaSearchProvider implements SearchProvider {
  ExaSearchProvider({required String apiKey, http.Client? client})
    : _apiKey = apiKey,
      _client = client ?? http.Client();

  final String _apiKey;
  final http.Client _client;

  static final Uri _endpoint = Uri.parse('https://api.exa.ai/search');
  static const int _maxHighlights = 2;
  static const int _maxTextLength = 300;

  @override
  Future<List<SearchResult>> search(String query, {required int count}) async {
    final request = _client.post(
      _endpoint,
      headers: {'Content-Type': 'application/json', 'x-api-key': _apiKey},
      body: jsonEncode({
        'query': query,
        'numResults': count,
        'contents': {'highlights': true},
      }),
    );
    final decoded = await decodeSearchResponse(request, providerName: 'Exa');
    final results = decoded is Map<String, Object?> ? decoded['results'] : null;
    if (results is! List) {
      throw const SearchException('Exa returned malformed JSON.');
    }
    return [
      for (final item in results)
        if (item is Map<String, Object?>) _toResult(item),
    ];
  }

  static SearchResult _toResult(Map<String, Object?> item) {
    return SearchResult(
      title: _string(item['title']),
      url: _string(item['url']),
      snippet: _snippet(item),
    );
  }

  static String _snippet(Map<String, Object?> item) {
    final highlights = item['highlights'];
    if (highlights is List) {
      final parts = highlights
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .take(_maxHighlights);
      if (parts.isNotEmpty) return parts.join(' … ');
    }
    final text = _string(item['text']).trim();
    if (text.length <= _maxTextLength) return text;
    return '${text.substring(0, _maxTextLength)}…';
  }

  static String _string(Object? value) => value is String ? value : '';
}
