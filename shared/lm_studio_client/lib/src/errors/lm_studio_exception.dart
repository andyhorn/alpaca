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
/// A 401 for a missing or a malformed token was confirmed against a live
/// server on 2026-12-17. A well-formed but invalid or revoked token, and a
/// 403 for a token that lacks a permission, are unverified; both map here
/// too, as does any error body with the `invalid_api_key` code, except a
/// download job in a 200 from a download endpoint. Such a job body has
/// never been observed; its error is assumed to be about the download
/// rather than this server's token, which is unverified, and its text is
/// replaced by `DownloadJobDto.keyRejectedError`. LM Studio echoes the
/// first characters of a malformed token in its error message, so the
/// message is always fixed text and the response body is never shown.
final class LmStudioAuthException extends LmStudioException
    implements BackendApiException {
  const LmStudioAuthException({
    required this.statusCode,
    required this.tokenSent,
  }) : super(tokenSent ? rejectedMessage : requiredMessage);

  /// The user-facing text when a token was sent and rejected.
  static const String rejectedMessage =
      'LM Studio rejected the token. Check it in '
      'Developers → Server Settings → Manage Tokens.';

  /// The user-facing text when no token was sent.
  static const String requiredMessage =
      'This server requires an API token. Add one on the Servers screen.';

  /// The HTTP status code: 401 or 403, or the status of an error body that
  /// carries the `invalid_api_key` code.
  @override
  final int statusCode;

  /// Whether the request carried an `Authorization` header.
  final bool tokenSent;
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
