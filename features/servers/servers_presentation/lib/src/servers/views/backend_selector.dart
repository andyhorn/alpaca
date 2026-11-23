import 'package:material_ui/material_ui.dart';
import 'package:servers_domain/servers_domain.dart';

/// Picks the kind of server being added, or shows it read-only.
///
/// The type is locked after creation, so [onChanged] is null when editing
/// and the current [value] is shown as plain text.
class BackendSelector extends StatelessWidget {
  const BackendSelector({
    super.key,
    required this.value,
    this.onChanged,
    this.enabled = true,
  });

  final BackendType value;

  /// Called with the newly chosen type; null makes the selector read-only.
  final ValueChanged<BackendType>? onChanged;

  /// Whether the choices respond to taps; false greys them out while keeping
  /// the selector visible.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    if (onChanged == null) {
      return InputDecorator(
        key: const Key('backend-readonly'),
        decoration: const InputDecoration(labelText: 'Server type'),
        child: Text(value.label),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<BackendType>(
        key: const Key('backend-selector'),
        segments: [
          for (final type in BackendType.values)
            ButtonSegment(value: type, label: Text(type.label)),
        ],
        selected: {value},
        showSelectedIcon: false,
        onSelectionChanged: enabled
            ? (selection) => onChanged(selection.first)
            : null,
        style: SegmentedButton.styleFrom(minimumSize: const Size(0, 48)),
      ),
    );
  }
}
