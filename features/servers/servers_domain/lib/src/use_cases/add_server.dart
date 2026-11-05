import '../models/server_profile.dart';
import '../repositories/server_repository.dart';

class AddServer {
  final ServerRepository repository;

  const AddServer(this.repository);

  /// Adds [name]/[url] and returns the stored profile.
  Future<ServerProfile> call({
    required String name,
    required String url,
  }) {
    return repository.addServer(name: name, url: url);
  }
}
