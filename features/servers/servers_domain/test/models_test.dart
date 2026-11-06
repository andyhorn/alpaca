import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:patch/patch.dart';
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

    test('failure factory sets a readable error', () {
      final test = ConnectionTest.failure(
        'Failed to reach Ollama server at http://nope:11434',
      );

      expect(test.reachable, isFalse);
      expect(test.error, contains('Failed to reach'));
      expect(test.version, isNull);
      expect(test.latency, isNull);
    });
  });

  group('SystemPromptConfiguration.copyWith', () {
    const config = SystemPromptConfiguration(
      globalPrompt: 'Be brief.',
      modelPrompts: {'llama3': 'Be formal.'},
    );

    test('keeps every field when no argument is passed', () {
      expect(config.copyWith(), equals(config));
    });

    test('clears the global prompt only when asked', () {
      final cleared = config.copyWith(globalPrompt: const Clear());

      expect(cleared.globalPrompt, isNull);
      expect(cleared.modelPrompts, equals(config.modelPrompts));
    });
  });

  group('ServerProfile.copyWith', () {
    test('keeps prompts when only the name changes', () {
      final profile = ServerProfile(
        id: 'a',
        name: 'Local',
        url: 'http://localhost:11434',
        addedAt: DateTime.utc(2026, 11, 5),
        prompts: const SystemPromptConfiguration(globalPrompt: 'Be brief.'),
      );

      final updated = profile.copyWith(name: 'Renamed');

      expect(updated.prompts.globalPrompt, equals('Be brief.'));
    });
  });
}
