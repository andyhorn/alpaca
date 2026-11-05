import '../models/server_profile.dart';
import '../repositories/server_repository.dart';

class ListServers {
  final ServerRepository repository;

  const ListServers(this.repository);

  Future<List<ServerProfile>> call() {
    return repository.listServers();
  }
}
