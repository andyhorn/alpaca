import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// The composer at the bottom of the chat screen.
class ChatInput extends StatefulWidget {
  const ChatInput({
    super.key,
    required this.enabled,
    required this.onSubmitted,
    this.hintText,
  });

  /// Whether the message can be sent (a model is selected and none is
  /// streaming).
  final bool enabled;

  /// Called with the trimmed message text when the user sends.
  final ValueChanged<String> onSubmitted;

  final String? hintText;

  @override
  State<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends State<ChatInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!widget.enabled) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    widget.onSubmitted(text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: AppShapes.radiusSm2Border,
      borderSide: BorderSide(color: colors.outline),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 5,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: widget.hintText ?? 'Send a message',
                  isDense: true,
                  filled: false,
                  border: border,
                  enabledBorder: border,
                  focusedBorder: border.copyWith(
                    borderSide: BorderSide(color: colors.primary),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: widget.enabled ? _submit : null,
              tooltip: 'Send',
              icon: const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}
