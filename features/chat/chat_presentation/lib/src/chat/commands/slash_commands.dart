import 'slash_command.dart';

/// The built-in commands in picker order. A destructive command is never
/// first, so `/` followed by Enter cannot clear the conversation.
const slashCommands = <SlashCommand>[
  TemplateCommand(
    name: 'summarize',
    description: 'Summarize text concisely',
    prompt: 'Summarize the following concisely:\n\n',
  ),
  TemplateCommand(
    name: 'explain',
    description: 'Explain step by step',
    prompt: 'Explain this step by step, assuming little background:\n\n',
  ),
  TemplateCommand(
    name: 'translate',
    description: 'Translate into English or another language',
    prompt: 'Translate the following into English (or name a language):\n\n',
  ),
  TemplateCommand(
    name: 'fix',
    description: 'Fix grammar and spelling',
    prompt: 'Fix grammar and spelling, keep the meaning and tone:\n\n',
  ),
  ArgumentCommand(
    name: 'rename',
    description: 'Rename this conversation',
    argumentHint: '<title>',
  ),
  ActionCommand(
    name: 'new',
    description: 'Start a new chat',
    action: SlashCommandAction.newChat,
  ),
  ActionCommand(
    name: 'status',
    description: 'Show conversation details',
    action: SlashCommandAction.status,
  ),
  ActionCommand(
    name: 'clear',
    description: 'Clear this conversation',
    action: SlashCommandAction.clear,
  ),
];

/// The commands the picker offers for [input], in [slashCommands] order.
///
/// Only an input that starts with `/` and has no whitespace yet matches, so
/// the picker closes once an argument is being typed. The text after `/` is
/// matched case-insensitively as a prefix of the command name.
List<SlashCommand> matchSlashCommands(
  String input, {
  required SlashCommandContext context,
}) {
  if (!input.startsWith('/') || input.contains(RegExp(r'\s'))) {
    return const [];
  }
  final query = input.substring(1).toLowerCase();
  return [
    for (final command in slashCommands)
      if (command.name.startsWith(query) && _isAvailable(command, context))
        command,
  ];
}

bool _isAvailable(SlashCommand command, SlashCommandContext context) {
  return switch (command) {
    TemplateCommand() => true,
    ArgumentCommand() => context.canRename,
    ActionCommand(action: SlashCommandAction.newChat) => context.canNewChat,
    ActionCommand(action: SlashCommandAction.status) => context.canStatus,
    ActionCommand(action: SlashCommandAction.clear) => context.canClear,
  };
}
