import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lm_studio_client/src/client/sse_parser.dart';

import 'support/fixtures.dart';

void main() {
  group('SseParser.add', () {
    test('parses data events', () {
      final events = SseParser().add('data: one\n\ndata: two\n\n');

      expect(events.map((e) => e.data), ['one', 'two']);
      expect(events.map((e) => e.event), [null, null]);
    });

    test('reads the event name', () {
      final events = SseParser().add('event: error\ndata: boom\n\n');

      expect(events.single.event, 'error');
      expect(events.single.data, 'boom');
    });

    test('joins multiple data lines with newlines', () {
      final events = SseParser().add('data: a\ndata: b\n\n');

      expect(events.single.data, 'a\nb');
    });

    test('ignores comments and unknown fields', () {
      final events = SseParser().add(': ping\nid: 7\nretry: 1\ndata: x\n\n');

      expect(events.single.data, 'x');
    });

    test('keeps a data value without a leading space', () {
      final events = SseParser().add('data:x\n\n');

      expect(events.single.data, 'x');
    });

    test('handles CRLF line endings', () {
      final events = SseParser().add(
        'event: error\r\ndata: boom\r\n\r\ndata: two\r\n\r\n',
      );

      expect(events.map((e) => e.event), ['error', null]);
      expect(events.map((e) => e.data), ['boom', 'two']);
    });

    test('handles bare CR line endings', () {
      final parser = SseParser();

      final events = [
        ...parser.add('data: a\r\rdata: b\r\r'),
        ...parser.close(),
      ];

      expect(events.map((e) => e.data), ['a', 'b']);
    });

    test('handles a CRLF pair split across reads', () {
      final parser = SseParser();

      expect(parser.add('data: a\r'), isEmpty);
      expect(parser.add('\n\r'), isEmpty);
      final events = parser.add('\n');

      expect(events.single.data, 'a');
    });

    test('handles a line split across reads', () {
      final parser = SseParser();

      expect(parser.add('da'), isEmpty);
      expect(parser.add('ta: hel'), isEmpty);
      expect(parser.add('lo\n'), isEmpty);
      final events = parser.add('\n');

      expect(events.single.data, 'hello');
    });

    test('handles an event split across reads, one character at a time', () {
      final parser = SseParser();
      const input = 'event: error\r\ndata: {"a":1}\r\n\r\n';

      final events = [for (final char in input.split('')) ...parser.add(char)];

      expect(events.single.event, 'error');
      expect(events.single.data, '{"a":1}');
    });
  });

  group('SseParser.close', () {
    test('flushes an event that has no terminating blank line', () {
      final parser = SseParser();

      expect(parser.add('data: [DONE]'), isEmpty);
      final events = parser.close();

      expect(events.single.data, '[DONE]');
    });

    test('flushes a trailing CR', () {
      final parser = SseParser()..add('data: x\r');

      expect(parser.close().single.data, 'x');
    });

    test('returns nothing when no event is pending', () {
      final parser = SseParser()..add('data: x\n\n');

      expect(parser.close(), isEmpty);
    });
  });

  group('SseParser.bind', () {
    test('decodes UTF-8 split inside a character', () async {
      final bytes = utf8.encode('data: café\n\n');
      final split = bytes.indexOf(0xC3) + 1;
      final stream = Stream<List<int>>.fromIterable([
        bytes.sublist(0, split),
        bytes.sublist(split),
      ]);

      final events = await SseParser().bind(stream).toList();

      expect(events.single.data, 'café');
    });

    test('cancelling cancels the source', () async {
      var cancelled = false;
      final source = StreamController<List<int>>(
        onCancel: () => cancelled = true,
      );
      final subscription = SseParser().bind(source.stream).listen((_) {});
      source.add(utf8.encode('data: a\n\n'));
      await Future<void>.delayed(Duration.zero);

      await subscription.cancel();

      expect(cancelled, isTrue);
    });
  });

  group('recorded captures', () {
    Future<List<SseEvent>> parse(String name) {
      final bytes = Stream.value(utf8.encode(fixture(name)));
      return SseParser().bind(bytes).toList();
    }

    test(
      'sse_content.txt ends with [DONE] and carries a usage chunk',
      () async {
        final events = await parse('sse_content.txt');

        expect(events, hasLength(9));
        expect(events.last.data, '[DONE]');
        final usage = jsonDecode(events[events.length - 2].data) as Map;
        expect(usage['choices'], isEmpty);
        expect(usage['usage'], isNotNull);
      },
    );

    test('sse_reasoning_usage.txt parses every chunk', () async {
      final events = await parse('sse_reasoning_usage.txt');

      expect(events, hasLength(7));
      expect(events.every((e) => e.event == null), isTrue);
    });

    test('sse_tool_call.txt parses every chunk', () async {
      final events = await parse('sse_tool_call.txt');

      expect(events, hasLength(4));
      expect(events.last.data, '[DONE]');
    });

    test('sse_error_event.txt is an error event', () async {
      final events = await parse('sse_error_event.txt');

      expect(events.single.event, 'error');
      expect(jsonDecode(events.single.data), containsPair('error', isA<Map>()));
    });

    test('parses identically when split into 7-byte reads', () async {
      final bytes = utf8.encode(fixture('sse_content.txt'));
      final pieces = [
        for (var i = 0; i < bytes.length; i += 7)
          bytes.sublist(i, i + 7 > bytes.length ? bytes.length : i + 7),
      ];
      final whole = await parse('sse_content.txt');

      final split = await SseParser()
          .bind(Stream.fromIterable(pieces))
          .toList();

      expect(split.map((e) => e.data), whole.map((e) => e.data));
    });
  });
}
