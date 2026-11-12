import 'dart:math' as math;

import 'package:chat_data/src/tools/search_provider.dart';
import 'package:http/http.dart' as http;

/// Searches the web through the Brave Search API using the user's own key.
class BraveSearchProvider implements SearchProvider {
  BraveSearchProvider({required String apiKey, http.Client? client})
    : _apiKey = apiKey,
      _client = client ?? http.Client();

  final String _apiKey;
  final http.Client _client;

  static const int maxCount = 20;

  @override
  Future<List<SearchResult>> search(String query, {required int count}) async {
    final uri = Uri.https('api.search.brave.com', '/res/v1/web/search', {
      'q': query,
      'count': '${math.min(count, maxCount)}',
    });
    final request = _client.get(
      uri,
      headers: {'X-Subscription-Token': _apiKey, 'Accept': 'application/json'},
    );
    final decoded = await decodeSearchResponse(request, providerName: 'Brave');
    if (decoded is! Map<String, Object?>) {
      throw const SearchException('Brave returned malformed JSON.');
    }
    final web = decoded['web'];
    if (web is! Map<String, Object?>) return const [];
    final results = web['results'];
    if (results is! List) return const [];
    return [
      for (final item in results)
        if (item is Map<String, Object?>) _toResult(item),
    ];
  }

  static SearchResult _toResult(Map<String, Object?> item) {
    return SearchResult(
      title: _stripTags(item['title']),
      url: _string(item['url']),
      snippet: _stripTags(item['description']),
    );
  }

  static String _stripTags(Object? value) {
    return _string(value).replaceAll(RegExp('<[^>]+>'), '').trim();
  }

  static String _string(Object? value) => value is String ? value : '';
}
