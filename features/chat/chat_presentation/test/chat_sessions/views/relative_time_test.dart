import 'package:chat_presentation/chat_presentation.dart';
import 'package:clock/clock.dart';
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

  test('renders exactly one minute as minutes', () {
    expect(
      relativeTime(now.subtract(const Duration(minutes: 1)), now: now),
      '1m ago',
    );
  });

  test('renders exactly one hour as hours', () {
    expect(
      relativeTime(now.subtract(const Duration(hours: 1)), now: now),
      '1h ago',
    );
  });

  test('renders exactly one day as days', () {
    expect(
      relativeTime(now.subtract(const Duration(days: 1)), now: now),
      '1d ago',
    );
  });

  test('renders the calendar date at exactly seven days', () {
    expect(
      relativeTime(now.subtract(const Duration(days: 7)), now: now),
      'Oct 29',
    );
  });

  test('renders just under seven days as days', () {
    expect(
      relativeTime(now.subtract(const Duration(days: 6, hours: 23)), now: now),
      '6d ago',
    );
  });

  test('includes the year when it differs from now', () {
    expect(relativeTime(DateTime(2025, 11, 2), now: now), 'Nov 2 2025');
  });

  test('uses the ambient clock when now is omitted', () {
    final label = withClock(
      Clock.fixed(now),
      () => relativeTime(now.subtract(const Duration(minutes: 5))),
    );

    expect(label, '5m ago');
  });
}
