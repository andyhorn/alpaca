/// A command offered by the chat input's slash picker.
sealed class SlashCommand {
  const SlashCommand({required this.name, required this.description});

  /// The command name without its leading slash, for example `summarize`.
  final String name;

  /// A one-line description shown under the name in the picker.
  final String description;
}

/// Replaces the input with [prompt] so the user can append their text.
class TemplateCommand extends SlashCommand {
  const TemplateCommand({
    required super.name,
    required super.description,
    required this.prompt,
  });

  /// The text that replaces the input, ending where the user types next.
  final String prompt;
}

/// Takes an inline argument typed after the command name, for example
/// `/rename My title`.
class ArgumentCommand extends SlashCommand {
  const ArgumentCommand({
    required super.name,
    required super.description,
    required this.argumentHint,
  });

  /// A placeholder for the argument shown in the picker, such as `<title>`.
  final String argumentHint;
}

/// What an [ActionCommand] asks the chat to do.
enum SlashCommandAction {
  /// Open a fresh conversation.
  newChat,

  /// Show the conversation's details.
  status,

  /// Empty the current conversation.
  clear,
}

/// Runs [action] immediately when selected.
class ActionCommand extends SlashCommand {
  const ActionCommand({
    required super.name,
    required super.description,
    required this.action,
  });

  /// What selecting the command does.
  final SlashCommandAction action;
}

/// Which commands are available right now; a command whose flag is false is
/// left out of the picker.
class SlashCommandContext {
  const SlashCommandContext({
    this.canNewChat = false,
    this.canClear = false,
    this.canRename = false,
    this.canStatus = false,
  });

  /// Whether `/new` is offered.
  final bool canNewChat;

  /// Whether `/clear` is offered.
  final bool canClear;

  /// Whether `/rename` is offered and `/rename <title>` renames on submit.
  final bool canRename;

  /// Whether `/status` is offered.
  final bool canStatus;

  @override
  bool operator ==(Object other) =>
      other is SlashCommandContext &&
      other.canNewChat == canNewChat &&
      other.canClear == canClear &&
      other.canRename == canRename &&
      other.canStatus == canStatus;

  @override
  int get hashCode => Object.hash(canNewChat, canClear, canRename, canStatus);
}
