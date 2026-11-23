import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/ui_kit.dart';

import 'number_format.dart';

/// Checks [input] as a context length: a positive whole number, no larger
/// than [maxContextLength] when the backend reports one. Returns the error
/// message, or null when valid.
String? validateContextLength(String? input, {int? maxContextLength}) {
  final length = int.tryParse(input?.trim() ?? '');
  if (length == null || length <= 0) {
    return 'Enter a whole number greater than 0';
  }
  if (maxContextLength != null && length > maxContextLength) {
    return 'At most ${formatCount(maxContextLength)}';
  }
  return null;
}

/// Asks for the context length to load a model with.
class ModelLoadDialog extends StatefulWidget {
  const ModelLoadDialog({
    super.key,
    required this.modelName,
    required this.initialContextLength,
    this.maxContextLength,
    this.confirmLabel = 'Load',
  });

  final String modelName;
  final int initialContextLength;

  /// The model's largest supported context; null leaves the input uncapped.
  final int? maxContextLength;

  final String confirmLabel;

  /// Shows the dialog; resolves to the chosen context length, or null when
  /// the user cancels.
  static Future<int?> show(
    BuildContext context, {
    required String modelName,
    required int initialContextLength,
    int? maxContextLength,
    String confirmLabel = 'Load',
  }) {
    return showDialog<int>(
      context: context,
      builder: (_) => ModelLoadDialog(
        modelName: modelName,
        initialContextLength: initialContextLength,
        maxContextLength: maxContextLength,
        confirmLabel: confirmLabel,
      ),
    );
  }

  @override
  State<ModelLoadDialog> createState() => _ModelLoadDialogState();
}

class _ModelLoadDialogState extends State<ModelLoadDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final max = widget.maxContextLength;
    final initial = widget.initialContextLength;
    final start = max != null && initial > max ? max : initial;
    _controller = TextEditingController(text: start.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.of(context).pop(int.parse(_controller.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final max = widget.maxContextLength;
    final helper = max == null ? null : 'Maximum ${formatCount(max)}';
    return AlertDialog(
      contentPadding: AppSpacing.dialogContent,
      title: Text(widget.modelName),
      content: Form(
        key: _formKey,
        child: TextFormField(
          style: Theme.of(context).textTheme.bodyMedium,
          key: const Key('context-length-field'),
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: AppInputDecorations.outlined(
            Theme.of(context).colorScheme,
            isDense: false,
            labelText: 'Context length (tokens)',
            helperText: helper,
          ),
          validator: (value) =>
              validateContextLength(value, maxContextLength: max),
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
