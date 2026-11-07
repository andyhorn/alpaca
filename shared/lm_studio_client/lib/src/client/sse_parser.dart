import 'dart:async';
import 'dart:convert';

/// One server-sent event.
class SseEvent {
  const SseEvent({required this.data, this.event});

  /// The `event:` name, or null for the default `message` event.
  final String? event;

  /// The `data:` lines joined with newlines.
  final String data;
}

/// Parses a `text/event-stream` body into [SseEvent]s.
///
/// Text may be fed in arbitrary pieces: lines, events and CRLF pairs can be
/// split across calls to [add].
class SseParser {
  String _buffer = '';
  String? _event;
  final List<String> _data = [];

  /// Decodes [bytes] as UTF-8 and parses the result into events.
  ///
  /// Cancelling the returned stream cancels [bytes].
  Stream<SseEvent> bind(Stream<List<int>> bytes) {
    late StreamController<SseEvent> controller;
    StreamSubscription<String>? subscription;
    controller = StreamController<SseEvent>(
      onListen: () {
        subscription = bytes
            // Utf8Decoder only transforms Stream<List<int>>, and a runtime
            // Stream<Uint8List> needs the cast to satisfy it.
            .cast<List<int>>()
            .transform(const Utf8Decoder())
            .listen(
              (text) => add(text).forEach(controller.add),
              onError: controller.addError,
              onDone: () {
                close().forEach(controller.add);
                unawaited(controller.close());
              },
            );
      },
      onPause: () => subscription?.pause(),
      onResume: () => subscription?.resume(),
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  /// Feeds [text] and returns the events it completed.
  List<SseEvent> add(String text) {
    _buffer += text;
    final events = <SseEvent>[];
    var start = 0;
    while (true) {
      final end = _lineEnd(start);
      if (end == null) break;
      final line = _buffer.substring(start, end.lineEnd);
      start = end.next;
      if (_handleLine(line) case final event?) events.add(event);
    }
    _buffer = _buffer.substring(start);
    return events;
  }

  /// Flushes the event in progress when the stream ends without a blank line.
  List<SseEvent> close() {
    final events = <SseEvent>[];
    if (_buffer.isNotEmpty) {
      final line = _buffer.endsWith('\r')
          ? _buffer.substring(0, _buffer.length - 1)
          : _buffer;
      if (_handleLine(line) case final event?) events.add(event);
      _buffer = '';
    }
    if (_dispatch() case final event?) events.add(event);
    return events;
  }

  ({int lineEnd, int next})? _lineEnd(int start) {
    for (var i = start; i < _buffer.length; i++) {
      final unit = _buffer.codeUnitAt(i);
      if (unit == 0x0A) return (lineEnd: i, next: i + 1);
      if (unit == 0x0D) {
        // A trailing CR may be the first half of a CRLF split across reads.
        if (i + 1 == _buffer.length) return null;
        final isCrlf = _buffer.codeUnitAt(i + 1) == 0x0A;
        return (lineEnd: i, next: isCrlf ? i + 2 : i + 1);
      }
    }
    return null;
  }

  SseEvent? _handleLine(String line) {
    if (line.isEmpty) return _dispatch();
    if (line.startsWith(':')) return null;

    final colon = line.indexOf(':');
    final field = colon == -1 ? line : line.substring(0, colon);
    var value = colon == -1 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);

    switch (field) {
      case 'event':
        _event = value;
      case 'data':
        _data.add(value);
    }
    return null;
  }

  SseEvent? _dispatch() {
    if (_data.isEmpty && _event == null) return null;
    final event = SseEvent(event: _event, data: _data.join('\n'));
    _event = null;
    _data.clear();
    return event;
  }
}
