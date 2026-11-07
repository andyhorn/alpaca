import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';

void main() {
  group('stripV1Suffix', () {
    test('removes a pasted /v1', () {
      expect(stripV1Suffix('http://host:1234/v1'), 'http://host:1234');
    });

    test('removes /v1 followed by slashes', () {
      expect(stripV1Suffix('http://host:1234/v1/'), 'http://host:1234');
    });

    test('is case-insensitive', () {
      expect(stripV1Suffix('http://host:1234/V1'), 'http://host:1234');
    });

    test('trims surrounding whitespace', () {
      expect(stripV1Suffix('  http://host:1234/v1  '), 'http://host:1234');
    });

    test('leaves a plain origin alone', () {
      expect(stripV1Suffix('http://host:1234'), 'http://host:1234');
    });

    test('leaves other paths alone', () {
      expect(stripV1Suffix('http://host/proxy'), 'http://host/proxy');
      expect(stripV1Suffix('http://host/api/v10'), 'http://host/api/v10');
    });

    test('only removes the last segment', () {
      expect(stripV1Suffix('http://host/v1/v1'), 'http://host/v1');
    });
  });

  group('urlAfterBackendSwitch', () {
    test('uses the new default when the field is empty', () {
      expect(
        urlAfterBackendSwitch(
          current: '  ',
          from: BackendType.ollama,
          to: BackendType.lmStudio,
        ),
        BackendType.lmStudio.defaultUrl,
      );
    });

    test('replaces the other backend default', () {
      expect(
        urlAfterBackendSwitch(
          current: BackendType.ollama.defaultUrl,
          from: BackendType.ollama,
          to: BackendType.lmStudio,
        ),
        BackendType.lmStudio.defaultUrl,
      );
      expect(
        urlAfterBackendSwitch(
          current: BackendType.lmStudio.defaultUrl,
          from: BackendType.lmStudio,
          to: BackendType.ollama,
        ),
        BackendType.ollama.defaultUrl,
      );
    });

    test('keeps an address the user typed', () {
      expect(
        urlAfterBackendSwitch(
          current: 'http://bigmac.local:1234',
          from: BackendType.ollama,
          to: BackendType.lmStudio,
        ),
        'http://bigmac.local:1234',
      );
    });

    test('keeps the new backend default when it is already there', () {
      expect(
        urlAfterBackendSwitch(
          current: BackendType.lmStudio.defaultUrl,
          from: BackendType.ollama,
          to: BackendType.lmStudio,
        ),
        'http://localhost:1234',
      );
    });
  });
}
