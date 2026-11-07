import '../models/backend_type.dart';
import '../models/server_profile.dart';
import '../repositories/server_repository.dart';

class AddServer {
  final ServerRepository repository;

  const AddServer(this.repository);

  /// Adds [name]/[url] as a [backendType] server and returns the stored
  /// profile.
  Future<ServerProfile> call({
    required String name,
    required String url,
    BackendType backendType = BackendType.ollama,
  }) {
    return repository.addServer(
      name: name,
      url: url,
      backendType: backendType,
    );
  }
}
