import '../repositories/server_repository.dart';

/// Lists the names of the models installed on a server.
class ListServerModelNames {
  final ServerRepository repository;

  const ListServerModelNames(this.repository);

  /// Returns the model names for the server with [serverId].
  Future<List<String>> call(String serverId) {
    return repository.listModelNames(serverId);
  }
}
