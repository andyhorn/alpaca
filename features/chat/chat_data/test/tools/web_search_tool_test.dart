import 'package:chat_data/src/tools/search_provider.dart';
import 'package:chat_data/src/tools/web_search_tool.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeProvider implements SearchProvider {
  _FakeProvider({this.results = const [], this.error});

  final List<SearchResult> results;
  final SearchException? error;
  String? lastQuery;
  int? lastCount;

  @override
  Future<List<SearchResult>> search(String query, {required int count}) async {
    lastQuery = query;
    lastCount = count;
    if (error != null) throw error!;
    return results;
  }
}

void main() {
  group('WebSearchTool', () {
    test('exposes the function spec the model advertises', () {
      final tool = WebSearchTool(_FakeProvider());

      expect(tool.name, 'web_search');
      final properties = tool.parameters['properties']! as Map<String, Object?>;
      expect(properties.keys, containsAll(['query', 'count']));
      expect(tool.parameters['required'], ['query']);
    });

    test('formats a numbered list', () async {
      final tool = WebSearchTool(
        _FakeProvider(
          results: const [
            SearchResult(title: 'One', url: 'https://one.test', snippet: 'a'),
            SearchResult(title: 'Two', url: 'https://two.test', snippet: 'b'),
          ],
        ),
      );

      final result = await tool.execute({'query': 'q'});

      expect(result.success, isTrue);
      expect(
        result.content,
        '1. One\n   https://one.test\n   a\n'
        '2. Two\n   https://two.test\n   b',
      );
    });

    test('truncates snippets and the whole result', () async {
      final long = SearchResult(
        title: 'T',
        url: 'https://t.test',
        snippet: 'y' * 1000,
      );
      final single = await WebSearchTool(_FakeProvider(results: [long]))
          .execute({'query': 'q'});
      expect(single.content, contains('${'y' * 300}…'));
      expect(single.content, isNot(contains('y' * 301)));

      final many = await WebSearchTool(
        _FakeProvider(
          results: List.filled(
            10,
            SearchResult(
              title: 'T' * 1000,
              url: 'https://t.test',
              snippet: long.snippet,
            ),
          ),
        ),
      ).execute({'query': 'q'});
      expect(
        many.content.length,
        lessThanOrEqualTo(WebSearchTool.maxResultLength + 20),
      );
      expect(many.content, endsWith('(truncated)'));
    });

    test('zero results succeed with a message', () async {
      final result = await WebSearchTool(_FakeProvider())
          .execute({'query': 'q'});

      expect(result, (success: true, content: 'No results found.'));
    });

    test('defaults and clamps count', () async {
      final provider = _FakeProvider();
      final tool = WebSearchTool(provider);

      await tool.execute({'query': 'q'});
      expect(provider.lastCount, 5);
      await tool.execute({'query': 'q', 'count': 99});
      expect(provider.lastCount, 10);
      await tool.execute({'query': 'q', 'count': 0});
      expect(provider.lastCount, 1);
      await tool.execute({'query': 'q', 'count': '3'});
      expect(provider.lastCount, 3);
    });

    test('a missing or empty query fails', () async {
      final tool = WebSearchTool(_FakeProvider());

      expect((await tool.execute({})).success, isFalse);
      expect((await tool.execute({'query': '  '})).success, isFalse);
      expect((await tool.execute({'query': 5})).success, isFalse);
    });

    test('provider errors become failures with their message', () async {
      final tool = WebSearchTool(
        _FakeProvider(error: const SearchException('Exa rate limit reached')),
      );

      final result = await tool.execute({'query': 'q'});

      expect(result, (success: false, content: 'Exa rate limit reached'));
    });
  });
}
