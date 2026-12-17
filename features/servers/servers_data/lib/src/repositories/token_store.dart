import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps API tokens apart from the saved profiles, one per profile id.
abstract interface class TokenStore {
  /// The token for the profile [id], or null when none is saved.
  Future<String?> read(String id);

  /// Saves [token] for the profile [id].
  Future<void> write(String id, String token);

  /// Removes the token for the profile [id].
  Future<void> delete(String id);
}

/// A [TokenStore] backed by the iOS Keychain.
///
/// Needs `WidgetsFlutterBinding.ensureInitialized()` before the first call
/// and the `keychain-access-groups` entitlement in `Runner.entitlements`.
class SecureTokenStore implements TokenStore {
  const SecureTokenStore([this._storage = const FlutterSecureStorage()]);

  /// The Keychain key prefix; the profile id follows it.
  static const String keyPrefix = 'lm_studio_token:';

  final FlutterSecureStorage _storage;

  String _key(String id) => '$keyPrefix$id';

  @override
  Future<String?> read(String id) => _storage.read(key: _key(id));

  @override
  Future<void> write(String id, String token) {
    return _storage.write(key: _key(id), value: token);
  }

  @override
  Future<void> delete(String id) => _storage.delete(key: _key(id));
}
