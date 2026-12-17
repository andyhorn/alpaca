import 'package:servers_domain/servers_domain.dart';

/// The one-line summary of a passed connection test, such as
/// `Connected · 12 ms`.
String connectionSummary(ConnectionTest test) {
  final latency = test.latency?.inMilliseconds ?? 0;
  return 'Connected · $latency ms';
}
