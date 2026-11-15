import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';

class _FakeCatalog implements ModelCatalogRepository {
  final List<String> searches = [];

  @override
  Future<List<CatalogModel>> search(String query) async {
    searches.add(query);
    return [CatalogModel(id: 'a/$query')];
  }

  @override
  Future<List<CatalogQuantization>> quantizations(String repoId) async => [
    const CatalogQuantization(label: 'Q4_K_M', sizeBytes: 10),
  ];
}

void main() {
  group('SearchCatalog', () {
    test('trims the query before searching', () async {
      final catalog = _FakeCatalog();

      final results = await SearchCatalog(catalog)('  qwen ');

      expect(catalog.searches, ['qwen']);
      expect(results.single.id, 'a/qwen');
    });

    test('a blank query returns nothing without searching', () async {
      final catalog = _FakeCatalog();

      expect(await SearchCatalog(catalog)('   '), isEmpty);
      expect(catalog.searches, isEmpty);
    });
  });

  test('ListCatalogQuantizations delegates to the catalog', () async {
    final result = await ListCatalogQuantizations(_FakeCatalog())('a/b');

    expect(result.single.label, 'Q4_K_M');
  });

  test('CatalogQuantization is sharded only with more than one file', () {
    expect(
      const CatalogQuantization(label: 'Q8_0', sizeBytes: 1).isSharded,
      isFalse,
    );
    expect(
      const CatalogQuantization(
        label: 'BF16',
        sizeBytes: 1,
        fileCount: 2,
      ).isSharded,
      isTrue,
    );
  });
}
