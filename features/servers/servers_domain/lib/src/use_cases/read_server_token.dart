import '../repositories/server_repository.dart';

class ReadServerToken {
  final ServerRepository repository;

  const ReadServerToken(this.repository);

  /// The API token saved for the profile [id], or null when there is none.
  Future<String?> call(String id) {
    return repository.readToken(id);
  }
}
