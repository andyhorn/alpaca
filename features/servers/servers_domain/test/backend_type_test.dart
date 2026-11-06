import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';

void main() {
  group('ServerProfile.backendType', () {
    test('a stored profile with no backendType reads as ollama', () {
      final profile = ServerProfile.fromJson(const {
        'id': 'one',
        'name': 'Home',
        'url': 'http://localhost:11434',
        'addedAt': '2026-11-01T00:00:00.000Z',
      });

      expect(profile.backendType, BackendType.ollama);
    });

    test('round-trips through JSON', () {
      final profile = ServerProfile(
        id: 'one',
        name: 'Studio',
        url: 'http://localhost:1234',
        addedAt: DateTime.utc(2026, 11, 1),
        backendType: .lmStudio,
      );

      final restored = ServerProfile.fromJson(profile.toJson());

      expect(restored.backendType, BackendType.lmStudio);
    });

    test('copyWith keeps the type by default and can replace it', () {
      final profile = ServerProfile(
        id: 'one',
        name: 'Studio',
        url: 'http://localhost:1234',
        addedAt: DateTime.utc(2026, 11, 1),
        backendType: .lmStudio,
      );

      final renamed = profile.copyWith(name: 'Renamed');
      final retyped = profile.copyWith(backendType: .ollama);

      expect(renamed.backendType, BackendType.lmStudio);
      expect(retyped.backendType, BackendType.ollama);
    });
  });
}
