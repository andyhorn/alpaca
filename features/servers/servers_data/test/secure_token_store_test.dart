import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servers_data/servers_data.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('keeps each token under the lm_studio_token:<id> key', () async {
    const storage = FlutterSecureStorage();
    const store = SecureTokenStore();

    await store.write('abc', 'secret');

    expect(await storage.read(key: 'lm_studio_token:abc'), 'secret');
    expect(await store.read('abc'), 'secret');
    expect(await store.read('other'), isNull);
  });

  test('delete removes the token', () async {
    const store = SecureTokenStore();
    await store.write('abc', 'secret');

    await store.delete('abc');

    expect(await store.read('abc'), isNull);
  });
}
