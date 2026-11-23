import '../models/backend_type.dart';
import '../models/connection_test_model.dart';
import '../repositories/server_repository.dart';

class TestServerConnection {
  final ServerRepository repository;

  const TestServerConnection(this.repository);

  /// Pings the [backendType] server at [url] and reports latency (and
  /// version, when the backend has one) or the failure.
  Future<ConnectionTest> call({
    required String url,
    required BackendType backendType,
  }) {
    return repository.testConnection(url: url, backendType: backendType);
  }
}
