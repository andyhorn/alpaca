import 'package:flutter_test/flutter_test.dart';
import 'package:utils/utils.dart';

void main() {
  group('NullableMap extension', () {
    test('returns null when object is null', () {
      String? value;
      final result = value.map((v) => v.toUpperCase());
      expect(result, isNull);
    });

    test('applies transform when object is not null', () {
      String? value = 'hello';
      final result = value.map((v) => v.toUpperCase());
      expect(result, equals('HELLO'));
    });

    test('works with different types', () {
      int? value = 5;
      final result = value.map((v) => v * 2);
      expect(result, equals(10));
    });

    test('returns null when transforming nullable int', () {
      int? value;
      final result = value.map((v) => v.toString());
      expect(result, isNull);
    });
  });
}
