import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// The API token input of the server dialog: obscured, with a toggle that
/// reveals it.
class ServerTokenField extends StatefulWidget {
  const ServerTokenField({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;

  /// Called when the user edits the text.
  final VoidCallback onChanged;

  @override
  State<ServerTokenField> createState() => _ServerTokenFieldState();
}

class _ServerTokenFieldState extends State<ServerTokenField> {
  bool _show = false;

  @override
  Widget build(BuildContext context) {
    final base = AppInputDecorations.outlined(
      Theme.of(context).colorScheme,
      isDense: false,
      labelText: 'API token (optional)',
      helperText: 'Only needed if Require Authentication is on',
    );
    final toggle = IconButton(
      key: const Key('server-token-toggle'),
      tooltip: _show ? 'Hide token' : 'Show token',
      icon: Icon(_show ? Icons.visibility_off : Icons.visibility),
      onPressed: () => setState(() => _show = !_show),
    );
    return TextField(
      style: Theme.of(context).textTheme.bodyMedium,
      key: const Key('server-token-field'),
      controller: widget.controller,
      decoration: base.copyWith(suffixIcon: toggle),
      obscureText: !_show,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.done,
      onChanged: (_) => widget.onChanged(),
    );
  }
}
