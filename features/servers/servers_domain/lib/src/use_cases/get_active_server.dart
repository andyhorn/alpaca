import '../models/server_profile.dart';
import '../repositories/server_repository.dart';

class GetActiveServer {
  final ServerRepository repository;

  const GetActiveServer(this.repository);

  /// The active profile, or null when no profile is saved.
  Future<ServerProfile?> call() {
    return repository.getActiveServer();
  }
}
