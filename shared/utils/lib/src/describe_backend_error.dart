import 'dart:async';

import 'backend_exception.dart';

/// Maps failures to what the user should do about them. Server-provided
/// API errors are shown as-is: they are usually actionable ("model 'x' not
/// found, try pulling it first").
String describeBackendError(Object error) {
  if (error is BackendNetworkException) return error.guidance;
  if (error is BackendApiException) {
    final detail = error.message.trim();
    return detail.isNotEmpty ? detail : 'The server returned an error.';
  }
  if (error is TimeoutException) {
    return 'The server took too long to respond.';
  }
  final message = error.toString().trim();
  return message.isEmpty ? 'Something went wrong.' : message;
}
