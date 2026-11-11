import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ui_kit/ui_kit.dart';

import '../app_dependencies.dart';

/// The web-fetch proxy editor, rendered as a footer on the servers screen
/// (S11): the proxy half of the old settings dialog, kept app-level so the
/// servers feature stays free of chat-tool concerns.
class WebProxyEditor extends StatefulWidget {
  const WebProxyEditor({super.key, required this.onSaved});

  /// Fires after a successful save so the app can reload its dependencies.
  final VoidCallback onSaved;

  @override
  State<WebProxyEditor> createState() => _WebProxyEditorState();
}

class _WebProxyEditorState extends State<WebProxyEditor> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    _controller.text = prefs.getString(webFetchProxyKey) ?? '';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // A proxy template must tell the tool where to put the target address.
    final proxy = _controller.text.trim();
    if (proxy.isNotEmpty && !proxy.contains('{url}')) {
      setState(() => _error = 'The template must contain {url}');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    if (proxy.isEmpty) {
      await prefs.remove(webFetchProxyKey);
    } else {
      await prefs.setString(webFetchProxyKey, proxy);
    }
    if (!mounted) return;
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              style: Theme.of(context).textTheme.bodyMedium,
              key: const Key('proxy-url-field'),
              controller: _controller,
              decoration:
                  AppInputDecorations.outlined(
                    Theme.of(context).colorScheme,
                    hintText: 'http://localhost:8787/?url={url}',
                  ).copyWith(
                    labelText: 'Web fetch proxy (optional)',
                    helperText:
                        'Relay for fetching pages that block CORS; must '
                        'contain {url}.',
                    errorText: _error,
                  ),
              keyboardType: TextInputType.url,
              autocorrect: false,
            ),
          ),
          const SizedBox(width: 8),
          Align(
            alignment: Alignment.topCenter,
            child: FilledButton(onPressed: _save, child: const Text('Save')),
          ),
        ],
      ),
    );
  }
}
