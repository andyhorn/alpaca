import 'package:servers_domain/servers_domain.dart';

/// The one-line summary of a passed connection test, such as
/// `LM Studio · 12 ms`. A version is added when the server reports one.
String connectionSummary(ConnectionTest test) {
  final latency = test.latency?.inMilliseconds ?? 0;
  final name = ['LM Studio', ?test.version].join(' ');
  return '$name · $latency ms';
}
