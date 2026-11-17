import 'package:chat_data/src/mappers/lm_studio_message_mapper.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final mapper = LmStudioMessageMapper();

  group('toApiTools', () {
    test('returns null for no specs', () {
      expect(mapper.toApiTools(const []), isNull);
    });

    test('maps name, description and parameters', () {
      final tools = mapper.toApiTools(const [
        domain.ToolSpec(
          name: 'web_fetch',
          description: 'Fetch a page',
          parameters: {'type': 'object'},
        ),
      ]);

      final function = tools!.single.function;
      expect(tools.single.type, 'function');
      expect(function.name, 'web_fetch');
      expect(function.description, 'Fetch a page');
      expect(function.parameters, {'type': 'object'});
    });

    test('maps empty parameters to null', () {
      final tools = mapper.toApiTools(const [
        domain.ToolSpec(name: 'ping', description: 'Ping'),
      ]);

      expect(tools!.single.function.parameters, isNull);
    });
  });

  group('toApiMessage', () {
    test('never sends usage to the server', () {
      const usage = domain.TokenUsage(promptTokens: 1, completionTokens: 2);
      final turns = [
        domain.Message(
          role: .assistant,
          content: 'Hi',
          usage: usage,
          totalUsage: usage,
        ),
        domain.Message(
          role: .assistant,
          content: '',
          usage: usage,
          totalUsage: usage,
          toolCalls: [domain.ToolCall(name: 'ping', arguments: '{}')],
        ),
      ];

      for (final turn in turns) {
        final json = mapper.toApiMessage(turn).toJson();

        expect(json.containsKey('usage'), isFalse);
        expect(json.containsKey('totalUsage'), isFalse);
        expect(json.keys, everyElement(isNot(contains('token'))));
      }
    });

    test('never sends the stopped flag to the server', () {
      final turns = [
        domain.Message(role: .assistant, content: 'Cut', stopped: true),
        domain.Message(
          role: .assistant,
          content: '',
          stopped: true,
          toolCalls: [domain.ToolCall(name: 'ping', arguments: '{}')],
        ),
      ];

      for (final turn in turns) {
        final json = mapper.toApiMessage(turn).toJson();

        expect(json.containsKey('stopped'), isFalse);
      }
    });

    test('maps a plain turn to role and content', () {
      final message = mapper.toApiMessage(
        domain.Message(role: .user, content: 'hello'),
      );

      expect(message.role, 'user');
      expect(message.content, 'hello');
      expect(message.toolCalls, isNull);
      expect(message.toolCallId, isNull);
    });

    test('a tool turn carries the id of the result it answers', () {
      final message = mapper.toApiMessage(
        domain.Message(
          role: .tool,
          content: 'page',
          toolResults: const [
            domain.ToolResult(toolCallId: 'call_1', content: 'page'),
          ],
        ),
      );

      expect(message.role, 'tool');
      expect(message.content, 'page');
      expect(message.toolCallId, 'call_1');
    });

    test('a tool turn without toolResults has no tool_call_id', () {
      final message = mapper.toApiMessage(
        domain.Message(role: .tool, content: 'page'),
      );

      expect(message.role, 'tool');
      expect(message.content, 'page');
      expect(message.toolCallId, isNull);
    });

    test('a tool turn with an empty toolResults list has no tool_call_id', () {
      final message = mapper.toApiMessage(
        domain.Message(role: .tool, content: 'page', toolResults: const []),
      );

      expect(message.toolCallId, isNull);
    });

    test('an assistant tool turn keeps string arguments and content', () {
      final message = mapper.toApiMessage(
        domain.Message(
          role: .assistant,
          content: '',
          toolCalls: [
            domain.ToolCall(
              id: 'call_1',
              name: 'web_fetch',
              arguments: '{"url":"https://a"}',
            ),
          ],
        ),
      );

      expect(message.role, 'assistant');
      expect(message.content, '');
      final call = message.toolCalls!.single;
      expect(call.id, 'call_1');
      expect(call.function.name, 'web_fetch');
      expect(call.function.arguments, '{"url":"https://a"}');
    });

    test('an assistant turn with an empty toolCalls list is plain', () {
      final message = mapper.toApiMessage(
        domain.Message(role: .assistant, content: 'hi', toolCalls: const []),
      );

      expect(message.content, 'hi');
      expect(message.toolCalls, isNull);
    });
  });
}
