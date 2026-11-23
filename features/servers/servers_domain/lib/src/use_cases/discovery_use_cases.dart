import 'dart:async';
import '../models/discovered_server.dart';
import '../models/server_profile.dart';
import '../models/connection_test_model.dart';
import '../repositories/server_repository.dart';

/// Triggers a network scan for LM Studio servers
class DiscoverServers {
  final ServerRepository repository;
  
  DiscoverServers(this.repository);
  
  Stream<DiscoveredServer> call() {
    return repository.discoverServers();
  }
}

/// Converts a discovered server to a saved profile
class AddDiscoveredServer {
  final ServerRepository repository;
  
  AddDiscoveredServer(this.repository);
  
  Future<ServerProfile> call(DiscoveredServer server, {String? name}) async {
    // Generate a default name if not provided
    final defaultName = server.ip ?? server.host;
    final finalName = name ?? defaultName;
    
    return repository.addServer(
      name: finalName,
      url: 'http://${server.host}:1234', // Default LM Studio port
    );
  }
}

/// Tests if a host responds to LM Studio's model list endpoint
class TestServerReachability {
  final ServerRepository repository;
  
  TestServerReachability(this.repository);
  
  Future<ConnectionTest> call(String host) async {
    return repository.testServerReachability(host);
  }
}