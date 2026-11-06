---
title: "feat: Alpaca - Server Discovery (LAN Scanning) (Phase 4)"
type: feat
date: 2026-11-06
status: complete
completed: 2026-11-06
---

# Alpaca - Server Discovery (LAN Scanning) Feature (Phase 4)

**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)

```
success-criteria:
  verify: flutter analyze (root + every package, zero issues)
  verify: flutter test (root + every package, all green)
  verify: manual (web) - "Discover" button in server management screen scans
         the local network for Ollama servers; discovered servers show
         host, IP, and version; "Add" button converts discovered server
         to a saved profile; discovery can be cancelled; works on same
         subnet as the device; errors handled gracefully
  VERIFICATION COMMAND: ./scripts/verify.sh
```

---

## Overview

This plan implements **server discovery via LAN scanning** (the Phase 4 "server discovery" item from the design doc). It adds automatic discovery of Ollama servers on the local network, reducing the need for manual URL entry and making it easier for users to connect to Ollama instances running on other devices on their network.

**Architecture:** Feature-First Clean Architecture (FFCA)

---

## Current State (verified 2026-11-06)

The servers feature is fully implemented with:
- ✅ Server profile management (add, edit, delete, activate)
- ✅ Connection testing via `GET /api/version`
- ✅ Manual server URL entry
- ✅ Per-server connection status tracking

---

## Feature Scope

### In Scope

1. **Network scanning** - Discover devices on the local network
2. **Ollama server detection** - Verify discovered hosts are running Ollama
3. **Discovery UI** - "Discover" button in server management screen
4. **Results display** - List of discovered servers with host, IP, and version
5. **Add discovered servers** - Convert discovered servers to saved profiles
6. **Discovery cancellation** - Allow users to cancel ongoing scans
7. **Error handling** - Network errors, timeouts, and failures
8. **Performance optimization** - Limit scan to current subnet, timeouts

### Not in Scope

- Discovery across subnets (only current subnet)
- Authentication with discovered servers
- Advanced network configuration
- Discovery scheduling or periodic scanning
- Discovery of servers on different network interfaces

---

## Architecture Decisions

- **C1 — Stream-based discovery.** Use `lan_scanner` for basic IP discovery, then verify each host with Ollama's `/api/version` endpoint. Discovery results stream in real-time for better UX.
- **C2 — Verification-first approach.** Only show servers that respond to `/api/version` to avoid false positives. This ensures only actual Ollama instances are discovered.
- **C3 — Integration with existing architecture.** Extend the existing servers feature rather than creating a new feature package. Reuse `ServerProfile`, `ConnectionTest`, and existing patterns.
- **C4 — Discovery service abstraction.** Create a `NetworkDiscoveryService` in the data layer to handle network scanning, allowing for future expansion with different discovery methods.
- **C5 — Lightweight UI.** Add discovery as a modal or section within the existing server management screen rather than a separate screen to maintain consistency.

---

## Layer-by-Layer Implementation

### servers_domain (extension)

#### New Model: DiscoveredServer
```dart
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
}
```

#### New Use Cases:
```dart
/// Triggers a network scan for Ollama servers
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
      url: 'http://${server.host}:11434', // Default Ollama port
    );
  }
}
```

#### Extended Repository Interface:
```dart
abstract interface class ServerRepository {
  // ... existing methods ...

  /// Discovers Ollama servers on the local network
  /// Emits discovered servers as they are found and verified
  Stream<DiscoveredServer> discoverServers();

  /// Tests if a host responds to Ollama's version endpoint
  Future<ConnectionTest> testServerReachability(String host);
}
```

### servers_data (extension)

#### New Service: NetworkDiscoveryService
```dart
/// Handles network scanning and Ollama server discovery
class NetworkDiscoveryService {
  final OllamaClientFactory _clientFactory;
  final Duration _timeout;
  final int _maxConcurrent;

  NetworkDiscoveryService({
    OllamaClientFactory? clientFactory,
    Duration? timeout,
    int? maxConcurrent,
  }) : _clientFactory = clientFactory ?? _defaultClientFactory,
       _timeout = timeout ?? const Duration(seconds: 5),
       _maxConcurrent = maxConcurrent ?? 10;

  /// Gets the current network subnet using network_info_plus
  Future<String> getCurrentSubnet() async {
    // Implementation will use network_info_plus
    throw UnimplementedError();
  }

  /// Scans the local network for potential Ollama servers
  Stream<DiscoveredServer> scanNetwork(String subnet) async* {
    // Implementation will use lan_scanner
    throw UnimplementedError();
  }

  /// Verifies if a host is running Ollama
  Future<DiscoveredServer> verifyServer(String host) async {
    // Implementation will test /api/version endpoint
    throw UnimplementedError();
  }

  static OllamaClient _defaultClientFactory(Uri baseUrl) {
    return OllamaClient(
      baseUrl,
      requestTimeout: const Duration(seconds: 5),
    );
  }
}
```

#### Extended Repository Implementation:
```dart
class ServerRepositoryImpl implements ServerRepository {
  // ... existing fields ...

  final NetworkDiscoveryService _discoveryService;

  ServerRepositoryImpl(
    this._prefs, {
    OllamaClientFactory? clientFactory,
    String Function()? idGenerator,
    NetworkDiscoveryService? discoveryService,
  }) : _discoveryService = discoveryService ?? NetworkDiscoveryService(),
       _clientFactory = clientFactory ?? _defaultClientFactory,
       _idGenerator = idGenerator ?? const Uuid().v4;

  @override
  Stream<DiscoveredServer> discoverServers() async* {
    try {
      final subnet = await _discoveryService.getCurrentSubnet();
      await for (final discovered in _discoveryService.scanNetwork(subnet)) {
        yield discovered;
      }
    } catch (error) {
      yield DiscoveredServer(
        host: 'error',
        discoveredAt: DateTime.now(),
        error: error.toString(),
      );
    }
  }

  @override
  Future<ConnectionTest> testServerReachability(String host) async {
    final stopwatch = Stopwatch()..start();
    try {
      final client = _clientFactory(Uri.parse('http://$host:11434'));
      final version = await client.getVersion();
      stopwatch.stop();
      return ConnectionTest.success(
        version: version.version,
        latency: stopwatch.elapsed,
      );
    } on OllamaException catch (error) {
      return ConnectionTest.failure(error.message);
    }
  }
}
```

### servers_presentation (extension)

#### New Bloc: ServerDiscoveryBloc
```dart
/// Manages the server discovery process
class ServerDiscoveryBloc extends Bloc<ServerDiscoveryEvent, ServerDiscoveryState> {
  final ServerRepository repository;
  final StreamController<DiscoveredServer> _discoveryController;
  StreamSubscription<DiscoveredServer>? _discoverySubscription;

  ServerDiscoveryBloc(this.repository) : super(const ServerDiscoveryState()) {
    on<DiscoveryStarted>(_onStarted);
    on<DiscoveryProgress>(_onProgress);
    on<DiscoveryCompleted>(_onCompleted);
    on<DiscoveryCancelled>(_onCancelled);
    on<ServerAddRequested>(_onAddRequested);
  }

  Future<void> _onStarted(
    DiscoveryStarted event,
    Emitter<ServerDiscoveryState> emit,
  ) async {
    emit(state.copyWith(
      isLoading: true,
      error: null,
      discoveredServers: [],
    ));

    _discoveryController = StreamController<DiscoveredServer>();
    _discoverySubscription = _discoveryController.listen((server) {
      add(DiscoveryProgress(server));
    });

    try {
      final discoveryStream = repository.discoverServers();
      await for (final server in discoveryStream) {
        _discoveryController.add(server);
      }
      add(DiscoveryCompleted());
    } catch (error) {
      add(DiscoveryProgress(DiscoveredServer(
        host: 'error',
        discoveredAt: DateTime.now(),
        error: error.toString(),
      )));
    }
  }

  void _onProgress(
    DiscoveryProgress event,
    Emitter<ServerDiscoveryState> emit,
  ) {
    final servers = List<DiscoveredServer>.from(state.discoveredServers);
    final existingIndex = servers.indexWhere((s) => s.host == event.server.host);
    
    if (existingIndex >= 0) {
      servers[existingIndex] = event.server;
    } else {
      servers.add(event.server);
    }

    emit(state.copyWith(
      discoveredServers: servers,
      isLoading: true,
    ));
  }

  void _onCompleted(
    DiscoveryCompleted event,
    Emitter<ServerDiscoveryState> emit,
  ) {
    emit(state.copyWith(isLoading: false));
    _cleanup();
  }

  void _onCancelled(
    DiscoveryCancelled event,
    Emitter<ServerDiscoveryState> emit,
  ) {
    emit(state.copyWith(isLoading: false));
    _cleanup();
  }

  Future<void> _onAddRequested(
    ServerAddRequested event,
    Emitter<ServerDiscoveryState> emit,
  ) async {
    emit(state.copyWith(isAdding: true));
    
    try {
      final profile = await repository.addServer(
        name: event.server.host,
        url: 'http://${event.server.host}:11434',
      );
      
      // Add to active servers if it's the only one
      final activeServer = await repository.getActiveServer();
      if (activeServer.id == profile.id || activeServer.url == profile.url) {
        // Already active or now active
      }
      
      emit(state.copyWith(isAdding: false));
    } catch (error) {
      emit(state.copyWith(
        isAdding: false,
        error: 'Failed to add server: ${error.toString()}',
      ));
    }
  }

  void _cleanup() {
    _discoverySubscription?.cancel();
    _discoveryController.close();
  }

  @override
  Future<void> close() {
    _cleanup();
    return super.close();
  }
}
```

#### New Events and States:
```dart
/// Events for ServerDiscoveryBloc
sealed class ServerDiscoveryEvent {
  const ServerDiscoveryEvent();
}

class DiscoveryStarted extends ServerDiscoveryEvent {
  const DiscoveryStarted();
}

class DiscoveryProgress extends ServerDiscoveryEvent {
  const DiscoveryProgress(this.server);

  final DiscoveredServer server;
}

class DiscoveryCompleted extends ServerDiscoveryEvent {
  const DiscoveryCompleted();
}

class DiscoveryCancelled extends ServerDiscoveryEvent {
  const DiscoveryCancelled();
}

class ServerAddRequested extends ServerDiscoveryEvent {
  const ServerAddRequested(this.server);

  final DiscoveredServer server;
}

/// State for ServerDiscoveryBloc
class ServerDiscoveryState {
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
}
```

#### New UI Components:
```dart
/// Server discovery screen integrated into existing server management
class ServerDiscoveryScreen extends StatelessWidget {
  final ServerRepository repository;

  const ServerDiscoveryScreen({required this.repository, super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ServerDiscoveryBloc(repository),
      child: const ServerDiscoveryView(),
    );
  }
}

/// Main view for server discovery
class ServerDiscoveryView extends StatelessWidget {
  const ServerDiscoveryView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServerDiscoveryBloc, ServerDiscoveryState>(
      builder: (context, state) {
        if (state.isLoading && state.discoveredServers.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.search),
                      label: const Text('Discover Servers'),
                      onPressed: () => context
                          .read<ServerDiscoveryBloc>()
                          .add(const DiscoveryStarted()),
                    ),
                  ),
                  if (state.isLoading)
                    IconButton(
                      icon: const Icon(Icons.cancel),
                      onPressed: () => context
                          .read<ServerDiscoveryBloc>()
                          .add(const DiscoveryCancelled()),
                    ),
                ],
              ),
            ),
            Expanded(
              child: state.discoveredServers.isEmpty
                  ? const Center(child: Text('No servers discovered'))
                  : ListView.builder(
                      itemCount: state.discoveredServers.length,
                      itemBuilder: (context, index) {
                        final server = state.discoveredServers[index];
                        return DiscoveredServerCard(
                          server: server,
                          onAdd: () => context
                              .read<ServerDiscoveryBloc>()
                              .add(ServerAddRequested(server)),
                          isAdding: state.isAdding,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Card for displaying a discovered server
class DiscoveredServerCard extends StatelessWidget {
  final DiscoveredServer server;
  final VoidCallback onAdd;
  final bool isAdding;

  const DiscoveredServerCard({
    required this.server,
    required this.onAdd,
    required this.isAdding,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(server.host),
        subtitle: _buildSubtitle(),
        trailing: server.isOllama
            ? ElevatedButton(
                onPressed: isAdding ? null : onAdd,
                child: isAdding
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Add'),
              )
            : const Text('Not Ollama'),
      ),
    );
  }

  Widget _buildSubtitle() {
    if (server.error != null) {
      return Text('Error: ${server.error}');
    }
    
    if (server.isOllama) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Version: ${server.version}'),
          if (server.latency != null)
            Text('Latency: ${server.latency!.inMs}ms'),
        ],
      );
    }
    
    return Text('Scanning...');
  }
}
```

### App Integration

#### Dependencies Update:
```yaml
# Add to pubspec.yaml
dependencies:
  lan_scanner: ^4.0.0
  network_info_plus: ^5.0.0
```

#### Route Extensions:
```dart
// In apps/alpaca_app/lib/routes/route_names.dart
@Route('servers/discover')
abstract class ServerDiscovery {}

// In apps/alpaca_app/lib/router.dart
GoRoute(
  path: 'servers/discover',
  builder: (context, state) => ServerDiscoveryScreen(
    repository: context.read<ServerRepository>(),
  ),
),
```

#### UI Integration:
Add a "Discover" button to the existing server management screen that navigates to the discovery screen.

---

## Dependencies (pubspec deltas)

```yaml
# Add to servers_data pubspec.yaml
dependencies:
  lan_scanner: ^4.0.0
  network_info_plus: ^5.0.0

# Add to servers_domain pubspec.yaml
dev_dependencies:
  json_annotation: ^4.9.0
  build_runner: ^2.16.2
  json_serializable: ^6.8.0
```

Regenerate `discovered_server.g.dart`.

---

## Implementation Phases

### Phase 1: Domain and Data Infrastructure
**Status:** Planned
**Scope:** Create `DiscoveredServer` model, discovery use cases, and discovery service
**Files touched:** `features/servers/servers_domain/**`, `features/servers/servers_data/**`
**Acceptance:** unit tests green for discovery logic

### Phase 2: Presentation Layer
**Status:** Planned
**Scope:** Create `ServerDiscoveryBloc`, discovery UI components
**Files touched:** `features/servers/servers_presentation/**`
**Acceptance:** presentation tests green

### Phase 3: App Integration
**Status:** Planned
**Scope:** Add routes, integrate discovery into server management screen
**Files touched:** `apps/alpaca_app/**`
**Acceptance:** app tests green, discovery accessible from server screen

### Phase 4: Verification & Documentation
**Status:** Planned
**Scope:** Manual testing, documentation updates
**Files touched:** `docs/alignment/**`, `AGENTS.md`
**Acceptance:** success-criteria block green

---

## Test Plan

- **Domain:** `DiscoveredServer` JSON serialization, copyWith
- **Data:** network scanning, server verification, error handling
- **Presentation:** discovery bloc states, UI components, error states
- **Integration:** end-to-end discovery flow, adding discovered servers

---

## Acceptance Criteria

**Server Discovery complete when:**
- [ ] "Discover" button appears in server management screen
- [ ] Discovery scans local network for Ollama servers
- [ ] Discovered servers show host, IP, and version
- [ ] Only actual Ollama instances are shown (verified via /api/version)
- [ ] "Add" button converts discovered server to saved profile
- [ ] Discovery can be cancelled in progress
- [ ] Network errors are handled gracefully
- [ ] `flutter analyze` + tests green for all packages
- [ ] Works on web platform (manual verification)

---

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Network scanning is slow on large networks | Implement timeout and limit concurrent scans |
| False positives from non-Ollama devices | Verify with /api/version before showing results |
| Privacy concerns about network scanning | Only scan local subnet, no sensitive data collected |
| Different behavior on different platforms | Test on all target platforms, handle platform-specific differences |
| Discovery interferes with existing app functionality | Run discovery in isolated stream, don't block UI |

---

## Open Questions (for plan review)

1. **Discovery trigger location.** Should discovery be a modal within the server screen or a separate route? *Recommendation: Modal to keep users in context.*
2. **Discovery timing.** Should discovery run automatically on app start or only on user request? *Recommendation: User-triggered only to avoid unexpected network traffic.*
3. **Discovery caching.** Should results be cached to avoid repeated scans? *Recommendation: No cache for simplicity, but could be added later.*