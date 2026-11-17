import 'dart:async';

/// Re-emits the events of a stream through [onEvent], forwarding cancel,
/// pause and resume straight to the source.
///
/// An `async*` generator parked in `await for` only notices a cancel when the
/// next event arrives, which leaves a silent request open. Forwarding the
/// cancel directly lets the HTTP client abort at once.
///
/// [onEvent] returns `true` to finish the stream early, which also cancels the
/// source. [onDone] runs when the source ends on its own, before the output
/// closes. A source error is forwarded and ends the stream.
Stream<R> forwardedStream<S, R>({
  required Stream<S> Function() source,
  required bool Function(S event, EventSink<R> sink) onEvent,
  void Function(EventSink<R> sink)? onDone,
}) {
  late final StreamController<R> controller;
  StreamSubscription<S>? subscription;

  void finish() {
    unawaited(subscription?.cancel());
    unawaited(controller.close());
  }

  void handle(S event) {
    try {
      if (onEvent(event, controller)) finish();
    } catch (error, stackTrace) {
      controller.addError(error, stackTrace);
      finish();
    }
  }

  void handleDone() {
    try {
      onDone?.call(controller);
    } catch (error, stackTrace) {
      controller.addError(error, stackTrace);
    }
    unawaited(controller.close());
  }

  controller = StreamController<R>(
    onListen: () {
      try {
        subscription = source().listen(
          handle,
          onError: (Object error, StackTrace stackTrace) {
            controller.addError(error, stackTrace);
            finish();
          },
          onDone: handleDone,
        );
      } catch (error, stackTrace) {
        controller.addError(error, stackTrace);
        finish();
      }
    },
    onPause: () => subscription?.pause(),
    onResume: () => subscription?.resume(),
    onCancel: () => subscription?.cancel(),
  );
  return controller.stream;
}
