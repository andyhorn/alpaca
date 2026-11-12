import 'package:chat_data/src/tools/search_provider.dart';
import 'package:chat_domain/chat_domain.dart';

/// Searches the web through a [SearchProvider] and returns a numbered list of
/// results for the model.
class WebSearchTool implements ChatTool {
  WebSearchTool(this._provider);

  final SearchProvider _provider;

  static const int defaultCount = 5;
  static const int maxCount = 10;
  static const int maxSnippetLength = 300;
  static const int maxResultLength = 6000;

  @override
  String get name => 'web_search';

  @override
  String get description =>
      'Searches the web and returns titles, addresses and snippets. '
      'Use it to find current information or pages to read with web_fetch.';

  @override
  Map<String, Object?> get parameters => const {
    'type': 'object',
    'properties': {
      'query': {'type': 'string', 'description': 'The search query.'},
      'count': {
        'type': 'integer',
        'description': 'How many results to return (1 to 10, default 5).',
      },
    },
    'required': ['query'],
  };

  @override
  Future<({bool success, String content})> execute(
    Map<String, Object?> arguments,
  ) async {
    final query = arguments['query'];
    if (query is! String || query.trim().isEmpty) {
      return (success: false, content: 'A non-empty "query" is required.');
    }
    final count = _count(arguments['count']);
    final List<SearchResult> results;
    try {
      results = await _provider.search(query.trim(), count: count);
    } on SearchException catch (error) {
      return (success: false, content: error.message);
    }
    if (results.isEmpty) return (success: true, content: 'No results found.');
    return (success: true, content: _format(results));
  }

  static int _count(Object? raw) {
    final value = switch (raw) {
      final int number => number,
      final num number => number.round(),
      final String text => int.tryParse(text.trim()),
      _ => null,
    };
    return (value ?? defaultCount).clamp(1, maxCount);
  }

  static String _format(List<SearchResult> results) {
    final entries = [
      for (final (index, result) in results.indexed)
        _entry(index + 1, result),
    ];
    final text = entries.join('\n');
    if (text.length <= maxResultLength) return text;
    return '${text.substring(0, maxResultLength)}\n… (truncated)';
  }

  static String _entry(int number, SearchResult result) {
    final snippet = _truncateSnippet(result.snippet);
    final lines = ['$number. ${result.title}', '   ${result.url}'];
    if (snippet.isNotEmpty) lines.add('   $snippet');
    return lines.join('\n');
  }

  static String _truncateSnippet(String snippet) {
    final flat = snippet.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (flat.length <= maxSnippetLength) return flat;
    return '${flat.substring(0, maxSnippetLength)}…';
  }
}
