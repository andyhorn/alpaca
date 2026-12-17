import '../repositories/server_repository.dart';

class SaveServerToken {
  final ServerRepository repository;

  const SaveServerToken(this.repository);

  /// Saves [token] for the profile [id]; an empty [token] removes it.
  Future<void> call(String id, String token) {
    return repository.saveToken(id, token);
  }
}
