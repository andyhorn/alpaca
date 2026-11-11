part of 'server_discovery_bloc.dart';

/// State for ServerDiscoveryBloc
class ServerDiscoveryState extends Equatable {
  const ServerDiscoveryState({
    this.isLoading = false,
    this.error,
    this.discoveredServers = const [],
    this.isAdding = false,
    this.hasScanned = false,
  });

  final bool isLoading;
  final String? error;
  final List<DiscoveredServer> discoveredServers;
  final bool isAdding;

  /// Whether a scan has been started since this bloc was created.
  final bool hasScanned;

  ServerDiscoveryState copyWith({
    bool? isLoading,
    String? error,
    List<DiscoveredServer>? discoveredServers,
    bool? isAdding,
    bool? hasScanned,
  }) {
    return ServerDiscoveryState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      discoveredServers: discoveredServers ?? this.discoveredServers,
      isAdding: isAdding ?? this.isAdding,
      hasScanned: hasScanned ?? this.hasScanned,
    );
  }

  @override
  List<Object> get props => [
        isLoading,
        error ?? '',
        discoveredServers,
        isAdding,
        hasScanned,
      ];
}