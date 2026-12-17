import '../models/connection_test.dart';
import '../repositories/server_repository.dart';

class TestServerConnection {
  final ServerRepository repository;

  const TestServerConnection(this.repository);

  /// Pings the LM Studio server at [url] and reports latency or the failure.
  ///
  /// [token] is sent as the API token when it is not null or empty.
  Future<ConnectionTest> call({required String url, String? token}) {
    return repository.testConnection(url: url, token: token);
  }
}
