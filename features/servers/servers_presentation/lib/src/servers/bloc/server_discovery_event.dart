part of 'server_discovery_bloc.dart';

/// Events for ServerDiscoveryBloc
sealed class ServerDiscoveryEvent extends Equatable {
  const ServerDiscoveryEvent();

  @override
  List<Object> get props => [];
}

class DiscoveryStarted extends ServerDiscoveryEvent {
  const DiscoveryStarted();

  @override
  List<Object> get props => [];
}

class DiscoveryProgress extends ServerDiscoveryEvent {
  const DiscoveryProgress(this.server);

  final DiscoveredServer server;

  @override
  List<Object> get props => [server];
}

class DiscoveryCompleted extends ServerDiscoveryEvent {
  const DiscoveryCompleted();

  @override
  List<Object> get props => [];
}

class DiscoveryFailed extends ServerDiscoveryEvent {
  const DiscoveryFailed(this.message);

  final String message;

  @override
  List<Object> get props => [message];
}

class DiscoveryCancelled extends ServerDiscoveryEvent {
  const DiscoveryCancelled();

  @override
  List<Object> get props => [];
}

class ServerAddRequested extends ServerDiscoveryEvent {
  const ServerAddRequested(this.server);

  final DiscoveredServer server;

  @override
  List<Object> get props => [server];
}
