import '../repositories/server_repository.dart';

class SetActiveServer {
  final ServerRepository repository;

  const SetActiveServer(this.repository);

  Future<void> call(String id) {
    return repository.setActiveServer(id);
  }
}
