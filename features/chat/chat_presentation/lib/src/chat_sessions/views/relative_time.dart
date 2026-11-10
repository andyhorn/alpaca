import 'package:clock/clock.dart';

/// The months used by [relativeTime], indexed by `DateTime.month - 1`.
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Renders [time] as a short relative label: "just now" within a minute,
/// "5m ago", "2h ago", "3d ago", then the calendar date ("Nov 2", or with
/// the year when it differs from [now]'s year).
String relativeTime(DateTime time, {DateTime? now}) {
  final reference = now ?? clock.now();
  final elapsed = reference.difference(time);
  if (elapsed < const Duration(minutes: 1)) return 'just now';
  if (elapsed < const Duration(hours: 1)) {
    return '${elapsed.inMinutes}m ago';
  }
  if (elapsed < const Duration(days: 1)) {
    return '${elapsed.inHours}h ago';
  }
  if (elapsed < const Duration(days: 7)) {
    return '${elapsed.inDays}d ago';
  }
  final month = _months[time.month - 1];
  final day = time.day;
  if (time.year != reference.year) {
    return '$month $day ${time.year}';
  }
  return '$month $day';
}
