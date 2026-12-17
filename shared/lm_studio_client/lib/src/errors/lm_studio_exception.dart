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

/// The LM Studio server rejected the API token (or the lack of one).
///
/// Both 401 and 403 map here. Which status LM Studio actually answers with
/// is UNVERIFIED against a live server.
final class LmStudioAuthException extends LmStudioException
    implements BackendApiException {
  const LmStudioAuthException({required this.statusCode}) : super(authMessage);

  /// The user-facing text for a rejected token.
  static const String authMessage =
      'LM Studio rejected the token. Check it in '
      'Developers → Server Settings → Manage Tokens.';

  /// The HTTP status code: 401 or 403.
  @override
  final int statusCode;
}

/// The LM Studio server could not be reached at all.
final class LmStudioNetworkException extends LmStudioException
    implements BackendNetworkException {
  const LmStudioNetworkException(super.message, {this.cause});

  /// The underlying exception, if any.
  final Object? cause;

  @override
  String get guidance =>
      'Could not reach the LM Studio server. Check that it is running '
      'and that the server URL in settings is correct.';
}
