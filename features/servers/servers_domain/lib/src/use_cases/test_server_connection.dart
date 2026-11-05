import '../models/connection_test.dart';
import '../repositories/server_repository.dart';

class TestServerConnection {
  final ServerRepository repository;

  const TestServerConnection(this.repository);

  /// Pings the Ollama server at [url] and reports version, latency, or the
  /// failure.
  Future<ConnectionTest> call(String url) {
    return repository.testConnection(url);
  }
}
