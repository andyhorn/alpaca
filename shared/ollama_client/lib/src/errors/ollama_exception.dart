import 'package:utils/utils.dart';

/// Base type for all errors thrown by the Ollama client.
sealed class OllamaException implements BackendException {
  const OllamaException(this.message);

  /// A human-readable description of the error.
  @override
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The Ollama server returned an error (non-2xx status or an `error` event).
final class OllamaApiException extends OllamaException
    implements BackendApiException {
  const OllamaApiException(super.message, {this.statusCode});

  /// The HTTP status code, when the error came from an HTTP response.
  @override
  final int? statusCode;
}

/// The Ollama server could not be reached at all.
final class OllamaNetworkException extends OllamaException
    implements BackendNetworkException {
  const OllamaNetworkException(super.message, {this.cause});

  /// The underlying exception, if any.
  final Object? cause;

  @override
  String get guidance =>
      'Could not reach the Ollama server. Check that it is running '
      'and that the server URL in settings is correct.';
}
