import 'package:utils/utils.dart';

/// Base type for all errors thrown by the Hugging Face client.
sealed class HuggingFaceException implements BackendException {
  const HuggingFaceException(this.message);

  @override
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Hugging Face answered with an error or an unexpected body.
final class HuggingFaceApiException extends HuggingFaceException
    implements BackendApiException {
  const HuggingFaceApiException(super.message, {this.statusCode});

  @override
  final int? statusCode;
}

/// Hugging Face could not be reached.
final class HuggingFaceNetworkException extends HuggingFaceException
    implements BackendNetworkException {
  const HuggingFaceNetworkException(super.message, {this.cause});

  final Object? cause;

  @override
  String get guidance =>
      'Could not reach Hugging Face. Check your internet connection.';
}
