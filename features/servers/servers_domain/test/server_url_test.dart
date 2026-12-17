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

  group('normalizeServerUrl', () {
    const cases = {
      'bigmac.local': 'http://bigmac.local:1234',
      'bigmac.local:5000': 'http://bigmac.local:5000',
      'bigmac.local:80': 'http://bigmac.local:80',
      'http://bigmac.local:80': 'http://bigmac.local:80',
      'https://lm.example.com:443': 'https://lm.example.com:443',
      'http://bigmac.local:80/v1': 'http://bigmac.local:80',
      '[fe80::1]:8080': 'http://[fe80::1]:8080',
      'bigmac.local/': 'http://bigmac.local:1234',
      'http://bigmac.local:1234/': 'http://bigmac.local:1234',
      '192.168.1.20': 'http://192.168.1.20:1234',
      '192.168.1.20:1234': 'http://192.168.1.20:1234',
      'http://bigmac.local': 'http://bigmac.local:1234',
      'HTTP://bigmac.local': 'http://bigmac.local:1234',
      'https://lm.example.com': 'https://lm.example.com',
      'http://bigmac.local:1234/v1': 'http://bigmac.local:1234',
      '  bigmac.local  ': 'http://bigmac.local:1234',
      '[fe80::1]': 'http://[fe80::1]:1234',
      'http://h:1234/v1?x=1': 'http://h:1234?x=1',
      'http://h:1234/?next=/v1': 'http://h:1234?next=/v1',
      'bigmac.local/proxy/': 'http://bigmac.local:1234/proxy',
      'http://h/v1/v1/': 'http://h:1234',
      'BigMac.Local:80': 'http://bigmac.local:80',
    };

    for (final MapEntry(key: input, value: expected) in cases.entries) {
      test('"$input" becomes $expected', () {
        final result = normalizeServerUrl(input);

        expect(result, expected);
        expect(isValidServerUrl(result), isTrue);
      });
    }

    test('keeps an explicit port on https', () {
      expect(
        normalizeServerUrl('https://lm.example.com:8443'),
        'https://lm.example.com:8443',
      );
    });

    test('is idempotent', () {
      for (final input in [...cases.keys, ...cases.values]) {
        final once = normalizeServerUrl(input);

        expect(normalizeServerUrl(once), once);
      }
    });

    test('empty input stays invalid', () {
      expect(isValidServerUrl(normalizeServerUrl('')), isFalse);
      expect(isValidServerUrl(normalizeServerUrl('   ')), isFalse);
    });

    test('input with whitespace inside stays invalid', () {
      expect(normalizeServerUrl('not a url'), 'not a url');
      expect(isValidServerUrl(normalizeServerUrl('not a url')), isFalse);
      expect(isValidServerUrl(normalizeServerUrl('big mac.local')), isFalse);
      expect(isValidServerUrl('http://big mac.local'), isFalse);
    });

    test('a scheme with no host stays invalid', () {
      expect(isValidServerUrl(normalizeServerUrl('http://')), isFalse);
    });
  });
}
