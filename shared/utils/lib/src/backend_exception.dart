/// A failure from a model server client, whichever backend it talks to.
abstract interface class BackendException implements Exception {
  /// A human-readable description of the error.
  String get message;
}

/// The server answered with an error.
abstract interface class BackendApiException implements BackendException {
  /// The HTTP status code, when the error came from an HTTP response.
  int? get statusCode;
}

/// The server could not be reached at all.
abstract interface class BackendNetworkException implements BackendException {
  /// What the user should do about it.
  String get guidance;
}
