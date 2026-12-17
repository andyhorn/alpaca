import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';

void main() {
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
      'http://h:': 'http://h:1234',
      'http://h/V1': 'http://h:1234',
      'v1': 'http://v1:1234',
      'http://v1/v1': 'http://v1:1234',
      'http://h/api/v10': 'http://h:1234/api/v10',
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

    test('leaves a mistyped scheme invalid', () {
      for (final input in [
        'http:/bigmac.local',
        'http//bigmac.local',
        'https:/h',
        'HTTP:/h',
        'https//h',
      ]) {
        expect(normalizeServerUrl(input), input);
        expect(isValidServerUrl(normalizeServerUrl(input)), isFalse);
      }
    });
  });
}
