import 'package:chat_data/src/tools/current_datetime_tool.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrentDatetimeTool', () {
    test('exposes a parameterless spec', () {
      final tool = CurrentDatetimeTool();

      expect(tool.name, equals('current_datetime'));
      expect(tool.parameters['type'], equals('object'));
    });

    test('reports iso time, offset, timezone, and weekday', () async {
      final now = DateTime(2026, 11, 11, 9, 5, 7);
      final tool = CurrentDatetimeTool(now: () => now);

      final result = await tool.execute({});

      final offset = now.timeZoneOffset;
      final sign = offset.isNegative ? '-' : '+';
      final hh = (offset.inMinutes.abs() ~/ 60).toString().padLeft(2, '0');
      final mm = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
      expect(result.success, isTrue);
      expect(result.content, startsWith('2026-11-11T09:05:07$sign$hh:$mm'));
      expect(result.content, contains('Timezone: ${now.timeZoneName}'));
      expect(result.content, contains('Weekday: Wednesday'));
    });

    test('uses the real clock by default', () async {
      final result = await CurrentDatetimeTool().execute({});

      expect(result.success, isTrue);
      expect(result.content, contains('Weekday:'));
    });
  });
}
