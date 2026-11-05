import 'package:flutter/material.dart';

/// Model-name input plus the pull button; disabled while a pull is active
/// (D-3: single active pull).
class ModelPullBar extends StatefulWidget {
  const ModelPullBar({
    super.key,
    required this.enabled,
    required this.onPull,
  });

  final bool enabled;
  final ValueChanged<String> onPull;

  @override
  State<ModelPullBar> createState() => _ModelPullBarState();
}

class _ModelPullBarState extends State<ModelPullBar> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty || !widget.enabled) return;
    widget.onPull(name);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('pull-name-field'),
              controller: _controller,
              enabled: widget.enabled,
              onSubmitted: (_) => _submit(),
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'Pull a model, e.g. llama3:8b',
                prefixIcon: Icon(Icons.download_outlined),
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: widget.enabled ? _submit : null,
            icon: const Icon(Icons.download),
            label: const Text('Pull'),
          ),
        ],
      ),
    );
  }
}
