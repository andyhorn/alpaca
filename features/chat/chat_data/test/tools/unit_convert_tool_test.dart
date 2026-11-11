import 'package:chat_data/src/tools/unit_convert_tool.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tool = UnitConvertTool();

  Future<({bool success, String content})> convert(
    Object? value,
    Object? from,
    Object? to,
  ) => tool.execute({'value': value, 'from': from, 'to': to});

  group('UnitConvertTool', () {
    test('exposes the function spec', () {
      expect(tool.name, equals('unit_convert'));
      expect(tool.parameters['required'], equals(['value', 'from', 'to']));
    });

    test('converts length', () async {
      final result = await convert(1, 'mile', 'km');

      expect(result.success, isTrue);
      expect(result.content, equals('1 mi = 1.609344 km'));
    });

    test('converts mass, volume, speed, time, and data size', () async {
      expect((await convert(1, 'kg', 'lb')).content, contains('2.204622622'));
      expect((await convert(1, 'gallon', 'liters')).content,
          contains('3.785411784'));
      expect((await convert(36, 'km/h', 'm/s')).content, contains('= 10 m/s'));
      expect((await convert(2, 'hours', 'minutes')).content,
          contains('= 120 min'));
      expect((await convert(1, 'GiB', 'MB')).content, contains('1073.741824'));
    });

    test('converts temperature', () async {
      expect((await convert(100, 'C', 'F')).content, equals('100 C = 212 F'));
      expect((await convert(32, 'fahrenheit', 'celsius')).content,
          equals('32 F = 0 C'));
      expect((await convert(0, 'C', 'K')).content, equals('0 C = 273.15 K'));
    });

    test('is case insensitive and accepts numeric strings', () async {
      final result = await convert('5', 'KM', 'Miles');

      expect(result.success, isTrue);
      expect(result.content, contains('5 km = 3.106855961 mi'));
    });

    test('rejects cross-category conversion listing supported units',
        () async {
      final result = await convert(1, 'kg', 'm');

      expect(result.success, isFalse);
      expect(result.content, contains('mass'));
      expect(result.content, contains('kg, g, mg, lb, oz, t'));
    });

    test('rejects unknown units', () async {
      final result = await convert(1, 'furlong', 'm');

      expect(result.success, isFalse);
      expect(result.content, contains('furlong'));
      expect(result.content, contains('length:'));
    });

    test('rejects invalid arguments', () async {
      expect((await convert('abc', 'm', 'ft')).success, isFalse);
      expect((await convert(null, 'm', 'ft')).success, isFalse);
      expect((await convert(1, '', 'ft')).success, isFalse);
      expect((await convert(1, 'm', null)).success, isFalse);
    });
  });
}
