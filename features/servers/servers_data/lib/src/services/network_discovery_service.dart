import 'dart:async';

import 'package:lan_scanner/lan_scanner.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:ollama_client/ollama_client.dart';
import 'package:servers_domain/servers_domain.dart';

/// Factory type for creating Ollama clients
typedef OllamaClientFactory = OllamaClient Function(Uri baseUrl);

/// Handles network scanning and Ollama server discovery
class NetworkDiscoveryService {
  final OllamaClientFactory _clientFactory;
  final Duration _timeout;

  NetworkDiscoveryService({
    OllamaClientFactory? clientFactory,
    Duration? timeout,
  }) : _clientFactory = clientFactory ?? _defaultClientFactory,
       _timeout = timeout ?? const Duration(seconds: 5);

  /// Gets the current network subnet using network_info_plus
  Future<String> getCurrentSubnet() async {
    final networkInfo = NetworkInfo();
    final ipAddress = await networkInfo.getWifiIP();
    
    if (ipAddress == null) {
      throw Exception('Could not determine network IP address');
    }
    
    // Extract subnet (e.g., "192.168.1" from "192.168.1.100")
    final parts = ipAddress.split('.');
    if (parts.length < 3) {
      throw Exception('Invalid IP address format');
    }
    
    return '${parts[0]}.${parts[1]}.${parts[2]}';
  }

  /// Scans the local network for potential Ollama servers
  Stream<DiscoveredServer> scanNetwork(String subnet) async* {
    final scanner = LanScanner();
    
    try {
      // Scan for active hosts using quickIcmpScanAsync
      final activeHosts = await scanner.quickIcmpScanAsync(
        subnet,
        firstIP: 1,
        lastIP: 254,
        timeout: _timeout,
      );
      
      // Create a stream controller to emit discovered servers
      final controller = StreamController<DiscoveredServer>();
      
      // Process each discovered host
      final futures = activeHosts.map((host) async {
        try {
          // Verify if it's an Ollama server
          final verified = await verifyServer(host.internetAddress.address);
          controller.add(verified);
        } catch (error) {
          // Add server with error
          controller.add(DiscoveredServer(
            host: host.internetAddress.address,
            discoveredAt: DateTime.now(),
            error: error.toString(),
          ));
        }
      });
      
      // Start processing
      await Future.wait(futures);
      
      // Close the controller
      await controller.close();
      
      // Stream the results
      yield* controller.stream;
    } catch (error) {
      yield DiscoveredServer(
        host: 'error',
        discoveredAt: DateTime.now(),
        error: error.toString(),
      );
    }
  }

  /// Verifies if a host is running Ollama
  Future<DiscoveredServer> verifyServer(String host) async {
    final stopwatch = Stopwatch()..start();
    
    try {
      final client = _clientFactory(Uri.parse('http://$host:11434'));
      final version = await client.getVersion();
      stopwatch.stop();
      
      return DiscoveredServer(
        host: host,
        discoveredAt: DateTime.now(),
        isOllama: true,
        version: version.version,
        latency: stopwatch.elapsed,
      );
    } on OllamaException catch (error) {
      return DiscoveredServer(
        host: host,
        discoveredAt: DateTime.now(),
        isOllama: false,
        error: error.message,
      );
    } catch (error) {
      return DiscoveredServer(
        host: host,
        discoveredAt: DateTime.now(),
        isOllama: false,
        error: error.toString(),
      );
    }
  }

  static OllamaClient _defaultClientFactory(Uri baseUrl) {
    return OllamaClient(
      baseUrl,
      requestTimeout: const Duration(seconds: 5),
    );
  }
}