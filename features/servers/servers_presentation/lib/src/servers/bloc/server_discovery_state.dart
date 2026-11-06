part of 'server_discovery_bloc.dart';

/// State for ServerDiscoveryBloc
class ServerDiscoveryState extends Equatable {
  const ServerDiscoveryState({
    this.isLoading = false,
    this.error,
    this.discoveredServers = const [],
    this.isAdding = false,
  });

  final bool isLoading;
  final String? error;
  final List<DiscoveredServer> discoveredServers;
  final bool isAdding;

  ServerDiscoveryState copyWith({
    bool? isLoading,
    String? error,
    List<DiscoveredServer>? discoveredServers,
    bool? isAdding,
  }) {
    return ServerDiscoveryState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      discoveredServers: discoveredServers ?? this.discoveredServers,
      isAdding: isAdding ?? this.isAdding,
    );
  }

  @override
  List<Object> get props => [
        isLoading,
        error ?? '',
        discoveredServers,
        isAdding,
      ];
}