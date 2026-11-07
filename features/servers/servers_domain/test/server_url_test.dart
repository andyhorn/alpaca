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

    test('leaves a host named v1 intact', () {
      expect(stripV1Suffix('http://v1'), 'http://v1');
      expect(stripV1Suffix('http://v1/'), 'http://v1/');
      expect(stripV1Suffix('http://v1:1234'), 'http://v1:1234');
    });

    test('strips /v1 after a host named v1', () {
      expect(stripV1Suffix('http://v1/v1'), 'http://v1');
    });

    test('keeps the query and the scheme', () {
      expect(
        stripV1Suffix('https://host:1234/v1?x=1'),
        'https://host:1234?x=1',
      );
    });

    test('keeps the old text rule for input with no host', () {
      expect(stripV1Suffix('host:1234/v1'), 'host:1234');
      expect(stripV1Suffix('not a url/v1/'), 'not a url');
      expect(stripV1Suffix('v1'), 'v1');
    });
  });

  group('urlAfterBackendSwitch', () {
    test('uses the new default when the field is empty', () {
      expect(
        urlAfterBackendSwitch(
          current: '  ',
          from: .ollama,
          to: .lmStudio,
        ),
        BackendType.lmStudio.defaultUrl,
      );
    });

    test('replaces the other backend default', () {
      expect(
        urlAfterBackendSwitch(
          current: BackendType.ollama.defaultUrl,
          from: .ollama,
          to: .lmStudio,
        ),
        BackendType.lmStudio.defaultUrl,
      );
      expect(
        urlAfterBackendSwitch(
          current: BackendType.lmStudio.defaultUrl,
          from: .lmStudio,
          to: .ollama,
        ),
        BackendType.ollama.defaultUrl,
      );
    });

    test('keeps an address the user typed', () {
      expect(
        urlAfterBackendSwitch(
          current: 'http://bigmac.local:1234',
          from: .ollama,
          to: .lmStudio,
        ),
        'http://bigmac.local:1234',
      );
    });

    test('keeps the new backend default when it is already there', () {
      expect(
        urlAfterBackendSwitch(
          current: BackendType.lmStudio.defaultUrl,
          from: .ollama,
          to: .lmStudio,
        ),
        'http://localhost:1234',
      );
    });
  });
}
