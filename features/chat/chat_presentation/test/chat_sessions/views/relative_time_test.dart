import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 5, 12);

  test('renders "just now" within a minute', () {
    expect(
      relativeTime(now.subtract(const Duration(seconds: 30)), now: now),
      'just now',
    );
  });

  test('renders minutes', () {
    expect(
      relativeTime(now.subtract(const Duration(minutes: 5)), now: now),
      '5m ago',
    );
  });

  test('renders hours', () {
    expect(
      relativeTime(now.subtract(const Duration(hours: 2)), now: now),
      '2h ago',
    );
  });

  test('renders days', () {
    expect(
      relativeTime(now.subtract(const Duration(days: 3)), now: now),
      '3d ago',
    );
  });

  test('renders the calendar date far in the past in the same year', () {
    expect(relativeTime(DateTime(2026, 10, 25), now: now), 'Oct 25');
  });

  test('includes the year when it differs from now', () {
    expect(relativeTime(DateTime(2025, 11, 2), now: now), 'Nov 2 2025');
  });
}
