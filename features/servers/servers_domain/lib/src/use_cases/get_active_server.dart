import '../models/server_profile.dart';
import '../repositories/server_repository.dart';

class GetActiveServer {
  final ServerRepository repository;

  const GetActiveServer(this.repository);

  /// The active profile; never null (at least one profile always exists).
  Future<ServerProfile> call() {
    return repository.getActiveServer();
  }
}
