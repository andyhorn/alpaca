import '../repositories/server_repository.dart';

class DeleteServer {
  final ServerRepository repository;

  const DeleteServer(this.repository);

  Future<void> call(String id) {
    return repository.deleteServer(id);
  }
}
