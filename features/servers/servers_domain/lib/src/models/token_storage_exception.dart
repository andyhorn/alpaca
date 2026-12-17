/// Thrown when an API token cannot be written to or removed from secure
/// storage. The message never includes the token.
class TokenStorageException implements Exception {
  const TokenStorageException();

  /// What the user sees.
  String get message => 'Could not save the token to the Keychain.';

  @override
  String toString() => message;
}
