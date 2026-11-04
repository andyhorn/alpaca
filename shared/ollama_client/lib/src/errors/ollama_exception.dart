/// Base type for all errors thrown by the Ollama client.
sealed class OllamaException implements Exception {
  const OllamaException(this.message);

  /// A human-readable description of the error.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The Ollama server returned an error (non-2xx status or an `error` event).
final class OllamaApiException extends OllamaException {
  const OllamaApiException(super.message, {this.statusCode});

  /// The HTTP status code, when the error came from an HTTP response.
  final int? statusCode;
}

/// The Ollama server could not be reached at all.
final class OllamaNetworkException extends OllamaException {
  const OllamaNetworkException(super.message, {this.cause});

  /// The underlying exception, if any.
  final Object? cause;
}
