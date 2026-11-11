import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:servers_domain/servers_domain.dart';

part 'server_discovery_event.dart';
part 'server_discovery_state.dart';

/// Manages the server discovery process
class ServerDiscoveryBloc extends Bloc<ServerDiscoveryEvent, ServerDiscoveryState> {
  final ServerRepository repository;
  StreamSubscription<DiscoveredServer>? _discoverySubscription;

  ServerDiscoveryBloc(this.repository) : super(const ServerDiscoveryState()) {
    on<DiscoveryStarted>(_onStarted);
    on<DiscoveryProgress>(_onProgress);
    on<DiscoveryCompleted>(_onCompleted);
    on<DiscoveryFailed>(_onFailed);
    on<DiscoveryCancelled>(_onCancelled);
    on<ServerAddRequested>(_onAddRequested);
  }

  Future<void> _onStarted(
    DiscoveryStarted event,
    Emitter<ServerDiscoveryState> emit,
  ) async {
    emit(state.copyWith(
      isLoading: true,
      hasScanned: true,
      error: null,
      discoveredServers: [],
    ));

    try {
      _discoverySubscription?.cancel();
      
      _discoverySubscription = repository.discoverServers().listen(
        (server) {
          // Use add() to ensure events are processed in order
          if (!isClosed) {
            add(DiscoveryProgress(server));
          }
        },
        onError: (Object error) {
          if (!isClosed) {
            add(DiscoveryFailed(error.toString()));
          }
        },
        onDone: () {
          if (!isClosed) {
            add(const DiscoveryCompleted());
          }
        },
      );
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(
          isLoading: false,
          error: error.toString(),
        ));
      }
    }
  }

  Future<void> _onProgress(
    DiscoveryProgress event,
    Emitter<ServerDiscoveryState> emit,
  ) async {
    emit(state.copyWith(
      discoveredServers: [...state.discoveredServers, event.server],
    ));
  }

  Future<void> _onCompleted(
    DiscoveryCompleted event,
    Emitter<ServerDiscoveryState> emit,
  ) async {
    emit(state.copyWith(isLoading: false));
    _discoverySubscription?.cancel();
    _discoverySubscription = null;
  }

  Future<void> _onFailed(
    DiscoveryFailed event,
    Emitter<ServerDiscoveryState> emit,
  ) async {
    emit(state.copyWith(isLoading: false, error: event.message));
    _discoverySubscription?.cancel();
    _discoverySubscription = null;
  }

  Future<void> _onCancelled(
    DiscoveryCancelled event,
    Emitter<ServerDiscoveryState> emit,
  ) async {
    emit(state.copyWith(isLoading: false));
    _discoverySubscription?.cancel();
    _discoverySubscription = null;
  }

  Future<void> _onAddRequested(
    ServerAddRequested event,
    Emitter<ServerDiscoveryState> emit,
  ) async {
    emit(state.copyWith(isAdding: true));
    try {
      // Add the server to the repository
      await repository.addServer(
        name: event.server.host,
        url: event.server.url,
      );
      emit(state.copyWith(isAdding: false));
    } catch (error) {
      emit(state.copyWith(
        isAdding: false,
        error: 'Failed to add server: ${error.toString()}',
      ));
    }
  }

  @override
  Future<void> close() {
    _discoverySubscription?.cancel();
    _discoverySubscription = null;
    return super.close();
  }
}