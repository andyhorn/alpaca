/// The result of pinging an Ollama server with `GET /api/version`.
///
/// A test is either successful — [version] and [latency] are set — or failed
/// — [error] carries a readable description of what went wrong.
class ConnectionTest {
  const ConnectionTest._({
    required this.reachable,
    this.version,
    this.latency,
    this.error,
  });

  /// A successful test: [version] and [latency] are set, [error] is null.
  factory ConnectionTest.success({
    required String version,
    required Duration latency,
  }) {
    return ConnectionTest._(
      reachable: true,
      version: version,
      latency: latency,
    );
  }

  /// A failed test: [error] is set, [version] and [latency] are null.
  factory ConnectionTest.failure(String error) {
    return ConnectionTest._(reachable: false, error: error);
  }

  /// True when the server answered.
  final bool reachable;

  /// The Ollama server version, e.g. `0.40.11`, when [reachable].
  final String? version;

  /// Round-trip time of the version request, when [reachable].
  final Duration? latency;

  /// A readable failure description, when not [reachable].
  final String? error;
}
