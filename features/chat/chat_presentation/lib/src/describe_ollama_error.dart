import 'dart:async';

import 'package:ollama_client/ollama_client.dart';

/// Maps failures to what the user should do about them. Server-provided
/// API errors are shown as-is: they are usually actionable ("model 'x' not
/// found, try pulling it first").
String describeOllamaError(Object error) {
  if (error is OllamaNetworkException) {
    return 'Could not reach the Ollama server. Check that it is running '
        'and that the server URL in settings is correct.';
  }
  if (error is OllamaApiException) {
    final detail = error.message.trim();
    return detail.isNotEmpty ? detail : 'The server returned an error.';
  }
  if (error is TimeoutException) {
    return 'The server took too long to respond.';
  }
  final message = error.toString().trim();
  return message.isEmpty ? 'Something went wrong.' : message;
}
