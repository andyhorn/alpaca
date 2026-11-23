import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/ui_kit.dart';

import '../commands/commands.dart';
import 'slash_command_picker.dart';

/// The composer at the bottom of the chat screen.
///
/// Typing `/` as the first character opens a picker of slash commands above
/// the field.
class ChatInput extends StatefulWidget {
  const ChatInput({
    super.key,
    required this.enabled,
    required this.onSubmitted,
    this.isSending = false,
    this.onStop,
    this.hintText,
    this.commandContext = const SlashCommandContext(),
    this.onAction,
    this.onRename,
  });

  /// Whether the message can be sent (a model is selected and none is
  /// streaming).
  final bool enabled;

  /// Called with the trimmed message text when the user sends.
  final ValueChanged<String> onSubmitted;

  /// Whether a reply is streaming; the Send button then becomes Stop.
  final bool isSending;

  /// Called when Stop is pressed while [isSending].
  final VoidCallback? onStop;

  final String? hintText;

  /// Which slash commands the picker offers.
  final SlashCommandContext commandContext;

  /// Called when an [ActionCommand] is selected; the input is already
  /// cleared.
  final ValueChanged<ActionCommand>? onAction;

  /// Called with the new title when `/rename <title>` is submitted.
  final ValueChanged<String>? onRename;

  @override
  State<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends State<ChatInput> {
  static final _renamePattern = RegExp(
    r'^/rename\s([\s\S]*)$',
    caseSensitive: false,
  );
  static final _lineBreaks = RegExp(r'\s*\n\s*');

  final _controller = TextEditingController();
  late final _focusNode = FocusNode(onKeyEvent: _handleKey);
  final _portal = OverlayPortalController();

  List<SlashCommand> _matches = const [];
  int _highlighted = 0;

  /// Set by Esc; keeps the picker closed until the input stops starting
  /// with `/`.
  bool _dismissed = false;

  bool get _isPickerOpen => _matches.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(ChatInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.commandContext != oldWidget.commandContext) {
      // The overlay cannot be shown or hidden during build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(_refreshMatches);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() => setState(_refreshMatches);

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) setState(() => _showMatches(const []));
  }

  void _refreshMatches() {
    final value = _controller.value;
    // Mid-composition text (an IME candidate) is not what the user typed yet.
    if (!value.composing.isCollapsed) return;
    if (!value.text.startsWith('/')) _dismissed = false;
    final matches = _dismissed || !_focusNode.hasFocus
        ? const <SlashCommand>[]
        : matchSlashCommands(value.text, context: widget.commandContext);
    _showMatches(matches);
  }

  void _showMatches(List<SlashCommand> matches) {
    final wasOpen = _isPickerOpen;
    if (!listEquals(matches, _matches)) _highlighted = 0;
    _matches = matches;
    if (matches.isEmpty) {
      _portal.hide();
      return;
    }
    _portal.show();
    if (!wasOpen) {
      SemanticsService.sendAnnouncement(
        View.of(context),
        matches.length == 1 ? '1 command' : '${matches.length} commands',
        Directionality.of(context),
      );
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (!_isPickerOpen || event is KeyUpEvent) return KeyEventResult.ignored;
    final isRepeat = event is KeyRepeatEvent;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _moveHighlight(1);
      case LogicalKeyboardKey.arrowUp:
        _moveHighlight(-1);
      case LogicalKeyboardKey.enter ||
          LogicalKeyboardKey.numpadEnter ||
          LogicalKeyboardKey.tab:
        if (!isRepeat) _select(_matches[_highlighted]);
      case LogicalKeyboardKey.escape:
        if (!isRepeat) {
          setState(() {
            _dismissed = true;
            _showMatches(const []);
          });
        }
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _moveHighlight(int delta) {
    setState(() {
      _highlighted = (_highlighted + delta) % _matches.length;
    });
  }

  void _select(SlashCommand command) {
    switch (command) {
      case TemplateCommand(:final prompt):
        _replaceText(prompt);
      case ArgumentCommand(:final name):
        _replaceText('/$name ');
      case ActionCommand():
        _controller.clear();
        widget.onAction?.call(command);
    }
    // The soft keyboard's send action unfocuses the field before
    // onSubmitted runs; selecting must leave the keyboard up.
    _focusNode.requestFocus();
  }

  void _replaceText(String text) {
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _submit() {
    final text = _controller.text;
    final onRename = widget.onRename;
    if (widget.commandContext.canRename && onRename != null) {
      if (_renamePattern.firstMatch(text) case final match?) {
        _rename(match.group(1)!, onRename);
        return;
      }
    }
    if (!widget.enabled) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _controller.clear();
    widget.onSubmitted(trimmed);
  }

  void _rename(String argument, ValueChanged<String> onRename) {
    final title = argument.replaceAll(_lineBreaks, ' ').trim();
    if (title.isEmpty) return;
    _controller.clear();
    onRename(title);
  }

  /// Enter, the keyboard's send action and the Send button all pick the
  /// highlighted command while the picker is open.
  void _send() {
    if (_isPickerOpen) {
      _select(_matches[_highlighted]);
    } else {
      _submit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final VoidCallback? onPressed = switch ((
      widget.isSending,
      widget.enabled,
    )) {
      (true, _) => widget.onStop,
      (_, true) => _send,
      _ => null,
    };
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: OverlayPortal.overlayChildLayoutBuilder(
                controller: _portal,
                overlayChildBuilder: (context, info) => _PickerPosition(
                  info: info,
                  child: SlashCommandPicker(
                    commands: _matches,
                    highlightedIndex: _highlighted,
                    onHighlighted: (index) =>
                        setState(() => _highlighted = index),
                    onSelected: _select,
                  ),
                ),
                child: TextField(
                  style: Theme.of(context).textTheme.bodyMedium,
                  controller: _controller,
                  focusNode: _focusNode,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.send,
                  // A non-null callback stops the send action from
                  // unfocusing the field while a command is being picked.
                  onEditingComplete: _isPickerOpen ? () {} : null,
                  onSubmitted: (_) => _send(),
                  decoration: AppInputDecorations.outlined(
                    colors,
                    hintText: widget.hintText ?? 'Send a message',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Part of the field's tap region, so pressing Send does not
            // unfocus the field and close the picker before the tap lands.
            TextFieldTapRegion(
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  foregroundColor: colors.onPrimary,
                  disabledForegroundColor: AppColors.getTextMutedColor(
                    colors.brightness,
                  ),
                  disabledBackgroundColor: AppColors.getSurfaceVariantColor(
                    colors.brightness,
                  ),
                ),
                onPressed: onPressed,
                tooltip: widget.isSending ? 'Stop' : 'Send',
                icon: Icon(widget.isSending ? Icons.stop : Icons.send),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Places the picker directly above the field, at the field's width, using
/// the space between the field and the top of the overlay.
class _PickerPosition extends StatelessWidget {
  const _PickerPosition({required this.info, required this.child});

  static const _gap = AppSpacing.xs;

  final OverlayChildLayoutInfo info;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final fieldTopLeft = MatrixUtils.transformPoint(
      info.childPaintTransform,
      Offset.zero,
    );
    final spaceAbove = fieldTopLeft.dy - _gap;
    return Stack(
      children: [
        Positioned(
          left: fieldTopLeft.dx,
          bottom: info.overlaySize.height - spaceAbove,
          width: info.childSize.width,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: spaceAbove.clamp(0, double.infinity),
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}
