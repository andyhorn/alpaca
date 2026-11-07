import 'package:utils/utils.dart';

/// Base type for all errors thrown by the LM Studio client.
sealed class LmStudioException implements BackendException {
  const LmStudioException(this.message);

  /// A human-readable description of the error.
  @override
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The LM Studio server returned an error (non-2xx status, an error body on a
/// 200, or an `error` event).
final class LmStudioApiException extends LmStudioException
    implements BackendApiException {
  const LmStudioApiException(super.message, {this.statusCode});

  /// The HTTP status code, when the error came from an HTTP response.
  @override
  final int? statusCode;
}

/// The LM Studio server could not be reached at all.
final class LmStudioNetworkException extends LmStudioException
    implements BackendNetworkException {
  /// When [hint] is set it is appended to both [message] and [guidance].
  LmStudioNetworkException(String message, {this.cause, this.hint})
    : super(_withHint(message, hint));

  /// The underlying exception, if any.
  final Object? cause;

  /// Extra advice for this environment, such as enabling CORS on web.
  final String? hint;

  @override
  String get guidance => _withHint(
    'Could not reach the LM Studio server. Check that it is running '
    'and that the server URL in settings is correct.',
    hint,
  );

  static String _withHint(String text, String? hint) {
    if (hint == null || hint.isEmpty) return text;
    return '$text $hint';
  }
}
