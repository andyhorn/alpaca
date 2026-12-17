import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';

void main() {
  group('ServerProfile', () {
    test('serializes to and from JSON', () {
      final profile = ServerProfile(
        id: 'abc-123',
        name: 'Local',
        url: 'http://localhost:11434',
        addedAt: DateTime.utc(2026, 11, 5, 9, 30),
      );

      final restored = ServerProfile.fromJson(profile.toJson());

      expect(restored.id, equals('abc-123'));
      expect(restored.name, equals('Local'));
      expect(restored.url, equals('http://localhost:11434'));
      expect(restored.addedAt, equals(DateTime.utc(2026, 11, 5, 9, 30)));
    });

    test('toJson round-trips through a list of encoded profiles', () {
      final a = ServerProfile(
        id: '1',
        name: 'A',
        url: 'http://a:11434',
        addedAt: DateTime.utc(2026, 1, 1),
      );
      final b = ServerProfile(
        id: '2',
        name: 'B',
        url: 'http://b:11434',
        addedAt: DateTime.utc(2026, 1, 2),
      );

      // The data layer stores profiles as a JSON array under one pref key.
      final encoded = jsonDecode(jsonEncode([a, b])) as List<dynamic>;
      final decoded = [
        for (final item in encoded)
          ServerProfile.fromJson(item as Map<String, dynamic>),
      ];

      expect(decoded, hasLength(2));
      expect(decoded[0].id, equals('1'));
      expect(decoded[1].url, equals('http://b:11434'));
    });

    test('copyWith updates fields and preserves the rest', () {
      final profile = ServerProfile(
        id: 'abc-123',
        name: 'Local',
        url: 'http://localhost:11434',
        addedAt: DateTime.utc(2026, 11, 5),
      );

      final updated = profile.copyWith(
        name: 'Local (M4)',
        url: 'http://10.0.0.5:11434',
      );

      expect(updated.name, equals('Local (M4)'));
      expect(updated.url, equals('http://10.0.0.5:11434'));
      expect(updated.id, equals('abc-123'));
      expect(updated.addedAt, equals(profile.addedAt));
    });
  });

  group('ConnectionTest', () {
    test('success factory sets version and latency', () {
      final test = ConnectionTest.success(
        version: '0.40.11',
        latency: const Duration(milliseconds: 12),
      );

      expect(test.reachable, isTrue);
      expect(test.version, equals('0.40.11'));
      expect(test.latency, equals(const Duration(milliseconds: 12)));
      expect(test.error, isNull);
    });

    test('success factory allows no version', () {
      final test = ConnectionTest.success(
        latency: const Duration(milliseconds: 12),
      );

      expect(test.reachable, isTrue);
      expect(test.version, isNull);
      expect(test.latency, equals(const Duration(milliseconds: 12)));
    });

    test('failure factory sets a readable error', () {
      final test = ConnectionTest.failure(
        'Failed to reach LM Studio server at http://nope:1234',
      );

      expect(test.reachable, isFalse);
      expect(test.error, contains('Failed to reach'));
      expect(test.version, isNull);
      expect(test.latency, isNull);
    });
  });

  group('ServerProfile.fromJson', () {
    test('ignores a stored prompts key', () {
      final profile = ServerProfile.fromJson({
        'id': 'old',
        'name': 'Old',
        'url': 'http://localhost:11434',
        'addedAt': '2026-11-01T00:00:00.000Z',
        'prompts': {
          'globalPrompt': 'Be brief.',
          'modelPrompts': {'llama3': 'Be formal.'},
        },
      });

      expect(profile.id, equals('old'));
      expect(profile.name, equals('Old'));
      expect(profile.toJson(), isNot(contains('prompts')));
    });

    test('ignores a stored backendType and does not write one', () {
      final profile = ServerProfile.fromJson({
        'id': 'old',
        'name': 'Old',
        'url': 'http://localhost:1234',
        'addedAt': '2026-11-01T00:00:00.000Z',
        'backendType': 'lmStudio',
      });

      expect(profile.toJson(), isNot(contains('backendType')));
    });
  });
}
