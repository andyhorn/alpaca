import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ui_kit/ui_kit.dart';

import '../app_dependencies.dart';

enum _SearchChoice {
  off('Off', null, ''),
  exa('Exa', webSearchProviderExa, 'Get a key at exa.ai.'),
  brave('Brave', webSearchProviderBrave, 'Get a key at brave.com/search/api.');

  const _SearchChoice(this.label, this.prefValue, this.keyHelp);

  final String label;
  final String? prefValue;
  final String keyHelp;

  static _SearchChoice fromPref(String? value) => values.firstWhere(
    (choice) => choice.prefValue == value,
    orElse: () => off,
  );
}

/// The web-search settings editor, rendered as a footer on the servers screen
/// on native builds: picks the search provider and holds the user's API key
/// for each.
class WebSearchEditor extends StatefulWidget {
  const WebSearchEditor({super.key, required this.onSaved});

  /// Fires after a successful save so the app can reload its dependencies.
  final VoidCallback onSaved;

  @override
  State<WebSearchEditor> createState() => _WebSearchEditorState();
}

class _WebSearchEditorState extends State<WebSearchEditor> {
  final _exaController = TextEditingController();
  final _braveController = TextEditingController();
  _SearchChoice _choice = _SearchChoice.off;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    _exaController.text = prefs.getString(webSearchExaKeyKey) ?? '';
    _braveController.text = prefs.getString(webSearchBraveKeyKey) ?? '';
    setState(() {
      _choice = _SearchChoice.fromPref(prefs.getString(webSearchProviderKey));
    });
  }

  @override
  void dispose() {
    _exaController.dispose();
    _braveController.dispose();
    super.dispose();
  }

  TextEditingController? get _selectedController => switch (_choice) {
    _SearchChoice.off => null,
    _SearchChoice.exa => _exaController,
    _SearchChoice.brave => _braveController,
  };

  void _select(_SearchChoice choice) {
    setState(() {
      _choice = choice;
      _error = null;
    });
  }

  Future<void> _writeKey(
    SharedPreferences prefs,
    String prefKey,
    TextEditingController controller,
  ) async {
    final value = controller.text.trim();
    if (value.isEmpty) {
      await prefs.remove(prefKey);
    } else {
      await prefs.setString(prefKey, value);
    }
  }

  Future<void> _save() async {
    final selected = _selectedController;
    if (selected != null && selected.text.trim().isEmpty) {
      setState(() => _error = 'Enter an API key to use ${_choice.label}');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await _writeKey(prefs, webSearchExaKeyKey, _exaController);
    await _writeKey(prefs, webSearchBraveKeyKey, _braveController);
    final providerValue = _choice.prefValue;
    if (providerValue == null) {
      await prefs.remove(webSearchProviderKey);
    } else {
      await prefs.setString(webSearchProviderKey, providerValue);
    }
    if (!mounted) return;
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _selectedController;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Web search', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<_SearchChoice>(
              key: const Key('search-provider-selector'),
              segments: [
                for (final choice in _SearchChoice.values)
                  ButtonSegment(value: choice, label: Text(choice.label)),
              ],
              selected: {_choice},
              showSelectedIcon: false,
              onSelectionChanged: (selection) => _select(selection.first),
              style: SegmentedButton.styleFrom(minimumSize: const Size(0, 48)),
            ),
          ),
          if (controller != null) ...[
            const SizedBox(height: 12),
            TextField(
              key: Key('search-key-field-${_choice.name}'),
              style: Theme.of(context).textTheme.bodyMedium,
              controller: controller,
              decoration:
                  AppInputDecorations.outlined(
                    Theme.of(context).colorScheme,
                  ).copyWith(
                    labelText: '${_choice.label} API key',
                    helperText: _choice.keyHelp,
                    errorText: _error,
                  ),
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
            ),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: _save, child: const Text('Save')),
          ),
        ],
      ),
    );
  }
}
