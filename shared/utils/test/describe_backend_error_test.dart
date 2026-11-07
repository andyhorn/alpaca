import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:utils/utils.dart';

class _NetworkError implements BackendNetworkException {
  const _NetworkError();

  @override
  String get message => 'raw transport detail';

  @override
  String get guidance => 'Check the server address.';
}

class _ApiError implements BackendApiException {
  const _ApiError(this.message);

  @override
  final String message;

  @override
  int? get statusCode => 500;
}

class _EmptyError {
  @override
  String toString() => '  ';
}

void main() {
  group('describeBackendError', () {
    test('shows the guidance, not the message, for a network error', () {
      expect(
        describeBackendError(const _NetworkError()),
        'Check the server address.',
      );
    });

    test('shows the server text for an API error', () {
      expect(
        describeBackendError(const _ApiError('  model not found  ')),
        'model not found',
      );
    });

    test('falls back when an API error has no text', () {
      expect(
        describeBackendError(const _ApiError(' ')),
        'The server returned an error.',
      );
    });

    test('describes a timeout', () {
      expect(
        describeBackendError(TimeoutException('slow')),
        'The server took too long to respond.',
      );
    });

    test('shows the text of any other error', () {
      expect(describeBackendError(StateError('bad')), 'Bad state: bad');
    });

    test('falls back when any other error has no text', () {
      expect(describeBackendError(_EmptyError()), 'Something went wrong.');
    });
  });
}
