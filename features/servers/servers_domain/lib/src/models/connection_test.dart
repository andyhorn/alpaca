/// The result of pinging a server.
///
/// A test is either successful — [latency] is set, and [version] when the
/// server reports one — or failed — [error] carries a readable description
/// of what went wrong.
class ConnectionTest {
  const ConnectionTest._({
    required this.reachable,
    this.version,
    this.latency,
    this.error,
  });

  /// A successful test: [latency] is set, [error] is null. [version] is null
  /// when the server does not report one.
  factory ConnectionTest.success({String? version, required Duration latency}) {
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

  /// The server version, when [reachable] and the server reports one.
  final String? version;

  /// Round-trip time of the test request, when [reachable].
  final Duration? latency;

  /// A readable failure description, when not [reachable].
  final String? error;
}
