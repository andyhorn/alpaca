import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter_test/flutter_test.dart';

const _all = SlashCommandContext(
  canNewChat: true,
  canClear: true,
  canRename: true,
  canStatus: true,
);

List<String> _names(String input, [SlashCommandContext context = _all]) => [
  for (final command in matchSlashCommands(input, context: context))
    command.name,
];

void main() {
  group('matchSlashCommands', () {
    test('"/" alone matches every command in picker order', () {
      expect(_names('/'), [
        'summarize',
        'explain',
        'translate',
        'fix',
        'rename',
        'new',
        'status',
        'clear',
      ]);
    });

    test('a destructive command is never first and /clear is last', () {
      final names = _names('/');
      expect(names.first, isNot('clear'));
      expect(names.last, 'clear');
    });

    test('matches the text after "/" as a prefix', () {
      expect(_names('/re'), ['rename']);
      expect(_names('/n'), ['new']);
      expect(_names('/summarize'), ['summarize']);
    });

    test('matches case-insensitively', () {
      expect(_names('/SU'), ['summarize']);
      expect(_names('/Cl'), ['clear']);
    });

    test('matches nothing when "/" is not the first character', () {
      expect(_names(''), isEmpty);
      expect(_names('su'), isEmpty);
      expect(_names(' /su'), isEmpty);
      expect(_names('a/'), isEmpty);
    });

    test('matches nothing once the input contains whitespace', () {
      expect(_names('/rename '), isEmpty);
      expect(_names('/rename x'), isEmpty);
      expect(_names('/su\n'), isEmpty);
    });

    test('matches nothing for an unknown command', () {
      expect(_names('/etc/hosts'), isEmpty);
      expect(_names('/foo'), isEmpty);
    });

    test('leaves out /new when canNewChat is false', () {
      expect(
        _names('/', const SlashCommandContext(canClear: true, canRename: true)),
        isNot(contains('new')),
      );
    });

    test('leaves out /clear when canClear is false', () {
      expect(
        _names(
          '/',
          const SlashCommandContext(canNewChat: true, canRename: true),
        ),
        isNot(contains('clear')),
      );
    });

    test('leaves out /rename when canRename is false', () {
      expect(
        _names(
          '/',
          const SlashCommandContext(canNewChat: true, canClear: true),
        ),
        isNot(contains('rename')),
      );
    });

    test('leaves out /status when canStatus is false', () {
      expect(
        _names(
          '/',
          const SlashCommandContext(
            canNewChat: true,
            canClear: true,
            canRename: true,
          ),
        ),
        isNot(contains('status')),
      );
    });

    test('always offers the templates', () {
      expect(_names('/', const SlashCommandContext()), [
        'summarize',
        'explain',
        'translate',
        'fix',
      ]);
    });
  });

  group('built-in templates', () {
    test('carry the prompts from the plan', () {
      final prompts = {
        for (final command in slashCommands.whereType<TemplateCommand>())
          command.name: command.prompt,
      };
      expect(prompts, {
        'summarize': 'Summarize the following concisely:\n\n',
        'explain': 'Explain this step by step, assuming little background:\n\n',
        'translate':
            'Translate the following into English (or name a language):\n\n',
        'fix': 'Fix grammar and spelling, keep the meaning and tone:\n\n',
      });
    });
  });
}
