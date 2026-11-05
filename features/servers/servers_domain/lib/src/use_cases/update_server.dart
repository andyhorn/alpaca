import '../models/server_profile.dart';
import '../repositories/server_repository.dart';

class UpdateServer {
  final ServerRepository repository;

  const UpdateServer(this.repository);

  Future<void> call(ServerProfile profile) {
    return repository.updateServer(profile);
  }
}
