import '../models/connection_test.dart';
import '../repositories/server_repository.dart';

class TestServerConnection {
  final ServerRepository repository;

  const TestServerConnection(this.repository);

  /// Pings the LM Studio server at [url] and reports latency or the failure.
  Future<ConnectionTest> call({required String url}) {
    return repository.testConnection(url: url);
  }
}
