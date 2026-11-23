import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// Model-name input plus the pull button; disabled while a pull is active
/// (D-3: single active pull).
class ModelPullBar extends StatefulWidget {
  const ModelPullBar({super.key, required this.enabled, required this.onPull});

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
              style: Theme.of(context).textTheme.bodyMedium,
              key: const Key('pull-name-field'),
              controller: _controller,
              enabled: widget.enabled,
              onSubmitted: (_) => _submit(),
              textInputAction: TextInputAction.done,
              decoration: AppInputDecorations.outlined(
                Theme.of(context).colorScheme,
                hintText: 'Pull a model by name or id',
                prefixIcon: const Icon(Icons.download_outlined, size: 20),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: widget.enabled ? _submit : null,
            child: const Text('Pull'),
          ),
        ],
      ),
    );
  }
}
