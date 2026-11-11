import 'package:chat_domain/chat_domain.dart';

/// Reports the current local date, time, timezone, and weekday.
class CurrentDatetimeTool implements ChatTool {
  CurrentDatetimeTool({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  String get name => 'current_datetime';

  @override
  String get description =>
      'Returns the current local date, time, timezone, and weekday.';

  @override
  Map<String, Object?> get parameters => const {
    'type': 'object',
    'properties': <String, Object?>{},
  };

  @override
  Future<({bool success, String content})> execute(
    Map<String, Object?> arguments,
  ) async {
    final now = _now().toLocal();
    final offset = _formatOffset(now.timeZoneOffset);
    final iso = '${_isoWithoutZone(now)}$offset';
    final weekday = _weekdays[now.weekday - 1];
    return (
      success: true,
      content:
          '$iso\nTimezone: ${now.timeZoneName} (UTC$offset)\nWeekday: $weekday',
    );
  }

  static String _isoWithoutZone(DateTime time) {
    return DateTime(
      time.year,
      time.month,
      time.day,
      time.hour,
      time.minute,
      time.second,
    ).toIso8601String().split('.').first;
  }

  static String _formatOffset(Duration offset) {
    final sign = offset.isNegative ? '-' : '+';
    final minutes = offset.inMinutes.abs();
    final hh = (minutes ~/ 60).toString().padLeft(2, '0');
    final mm = (minutes % 60).toString().padLeft(2, '0');
    return '$sign$hh:$mm';
  }
}
