/// The result of pinging a server.
///
/// A test is either successful — [latency] is set — or failed — [error]
/// carries a readable description of what went wrong.
class ConnectionTest {
  const ConnectionTest._({required this.reachable, this.latency, this.error});

  /// A successful test: [latency] is set, [error] is null.
  factory ConnectionTest.success({required Duration latency}) {
    return ConnectionTest._(reachable: true, latency: latency);
  }

  /// A failed test: [error] is set, [latency] is null.
  factory ConnectionTest.failure(String error) {
    return ConnectionTest._(reachable: false, error: error);
  }

  /// True when the server answered.
  final bool reachable;

  /// Round-trip time of the test request, when [reachable].
  final Duration? latency;

  /// A readable failure description, when not [reachable].
  final String? error;
}
