import 'package:utils/utils.dart';

/// A server answered with an error, without tying tests to a real client.
class FakeApiException implements BackendApiException {
  const FakeApiException(this.message, {this.statusCode});

  @override
  final String message;

  @override
  final int? statusCode;
}

/// A server that could not be reached.
class FakeNetworkException implements BackendNetworkException {
  const FakeNetworkException(this.message);

  @override
  final String message;

  @override
  String get guidance => 'Could not reach the server. Check the server URL.';
}
