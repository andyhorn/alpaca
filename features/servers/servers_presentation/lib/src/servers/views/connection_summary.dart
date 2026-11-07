import 'package:servers_domain/servers_domain.dart';

/// The one-line summary of a passed connection test, such as
/// `Ollama 0.40.11 · 12 ms`, or `LM Studio · 12 ms` when the backend
/// reports no version.
String connectionSummary(ConnectionTest test, BackendType backendType) {
  final latency = test.latency?.inMilliseconds ?? 0;
  final name = [backendType.label, ?test.version].join(' ');
  return '$name · $latency ms';
}
