import 'package:servers_domain/servers_domain.dart';

/// Discovers LM Studio servers on the local network.
class NetworkDiscoveryService {
  /// Discovers LM Studio servers on the current subnet.
  Stream<DiscoveredServer> scanNetwork(String subnet) async* {
    yield DiscoveredServer(
      host: '127.0.0.1',
      discoveredAt: DateTime.now(),
      error: null,
    );
  }

  /// Gets the current subnet being used.
  Future<String> getCurrentSubnet() async {
    return '192.168.1.0/24';
  }
}
