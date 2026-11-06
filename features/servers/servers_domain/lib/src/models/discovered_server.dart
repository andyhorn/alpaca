import 'package:json_annotation/json_annotation.dart';

part 'discovered_server.g.dart';

/// A server discovered on the network that may be running Ollama
@JsonSerializable()
class DiscoveredServer {
  final String host;
  final String? ip; // Null if hostname resolution fails
  final DateTime discoveredAt;
  final bool isOllama;
  final String? version; // Ollama version if isOllama is true
  final Duration? latency; // Response time if isOllama is true
  final String? error; // Error message if verification failed

  const DiscoveredServer({
    required this.host,
    this.ip,
    required this.discoveredAt,
    this.isOllama = false,
    this.version,
    this.latency,
    this.error,
  });

  factory DiscoveredServer.fromJson(Map<String, dynamic> json) =>
      _$DiscoveredServerFromJson(json);
  Map<String, dynamic> toJson() => _$DiscoveredServerToJson(this);

  DiscoveredServer copyWith({
    String? host,
    String? ip,
    DateTime? discoveredAt,
    bool? isOllama,
    String? version,
    Duration? latency,
    String? error,
  }) {
    return DiscoveredServer(
      host: host ?? this.host,
      ip: ip ?? this.ip,
      discoveredAt: discoveredAt ?? this.discoveredAt,
      isOllama: isOllama ?? this.isOllama,
      version: version ?? this.version,
      latency: latency ?? this.latency,
      error: error ?? this.error,
    );
  }

  /// Get the URL for this discovered server
  String get url => 'http://$host:11434';
}