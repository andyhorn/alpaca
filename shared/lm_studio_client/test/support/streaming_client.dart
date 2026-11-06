import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// An [http.BaseClient] that streams the response body in chosen pieces.
class StreamingClient extends http.BaseClient {
  StreamingClient({required this.chunks, this.status = 200, this.sendError}) {
    _body.onCancel = () => closeCount++;
  }

  /// Each entry is delivered as one stream chunk.
  final List<String> chunks;

  final int status;

  /// When set, [send] throws this instead of returning a response.
  final Object? sendError;

  /// Times the response body subscription was cancelled.
  int closeCount = 0;

  http.Request? lastRequest;

  final StreamController<List<int>> _body = StreamController<List<int>>();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (sendError case final error?) throw error;
    lastRequest = request as http.Request;
    return http.StreamedResponse(_body.stream, status);
  }

  /// Delivers every chunk, then closes the body.
  void pump() {
    for (final chunk in chunks) {
      _body.add(utf8.encode(chunk));
    }
    _body.close();
  }

  /// Delivers the first [count] chunks without closing the body.
  void pumpPartially(int count) {
    for (var i = 0; i < count; i++) {
      _body.add(utf8.encode(chunks[i]));
    }
  }

  /// Delivers the chunks from [start] on, then closes the body.
  void pumpRest(int start) {
    for (var i = start; i < chunks.length; i++) {
      _body.add(utf8.encode(chunks[i]));
    }
    _body.close();
  }

  /// Fails the body, simulating a connection lost mid-response.
  void pumpError(Object error) => _body.addError(error);
}

/// Flushes pending microtasks and event-loop turns.
Future<void> flush() => Future<void>.delayed(const Duration(milliseconds: 10));
