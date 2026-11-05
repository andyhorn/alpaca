import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_dependencies.dart';

/// Inputs the Ollama server address (and, on web, the web-fetch proxy
/// template) and persists them; [onSaved] fires after a successful save so
/// the caller can rebuild its dependencies.
class ServerSettingsDialog extends StatefulWidget {
  const ServerSettingsDialog({super.key, required this.onSaved});

  final VoidCallback onSaved;

  @override
  State<ServerSettingsDialog> createState() => _ServerSettingsDialogState();
}

class _ServerSettingsDialogState extends State<ServerSettingsDialog> {
  final _serverController = TextEditingController();
  final _proxyController = TextEditingController();
  String? _serverError;
  String? _proxyError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    _serverController.text =
        prefs.getString(serverUrlKey) ?? defaultServerUrl;
    _proxyController.text = prefs.getString(webFetchProxyKey) ?? '';
  }

  @override
  void dispose() {
    _serverController.dispose();
    _proxyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final serverUrl = _serverController.text.trim();
    final parsed = Uri.tryParse(serverUrl);
    if (serverUrl.isEmpty ||
        parsed == null ||
        parsed.host.isEmpty ||
        (parsed.scheme != 'http' && parsed.scheme != 'https')) {
      setState(
        () => _serverError =
            'Enter an absolute http(s) address, e.g. http://localhost:11434',
      );
      return;
    }

    // A proxy template must tell the tool where to put the target address.
    final proxy = _proxyController.text.trim();
    if (proxy.isNotEmpty && !proxy.contains('{url}')) {
      setState(
        () => _proxyError = 'The template must contain {url}',
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(serverUrlKey, serverUrl);
    if (kIsWeb) {
      if (proxy.isEmpty) {
        await prefs.remove(webFetchProxyKey);
      } else {
        await prefs.setString(webFetchProxyKey, proxy);
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Server settings'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('server-url-field'),
              controller: _serverController,
              decoration: InputDecoration(
                labelText: 'Ollama server URL',
                hintText: defaultServerUrl,
                errorText: _serverError,
              ),
              keyboardType: TextInputType.url,
              autocorrect: false,
            ),
            if (kIsWeb) ...[
              const SizedBox(height: 16),
              TextField(
                key: const Key('proxy-url-field'),
                controller: _proxyController,
                decoration: InputDecoration(
                  labelText: 'Web fetch proxy (optional)',
                  hintText: 'http://localhost:8787/?url={url}',
                  helperText:
                      'Relay for fetching pages that block CORS; must '
                      'contain {url}.',
                  errorText: _proxyError,
                ),
                keyboardType: TextInputType.url,
                autocorrect: false,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
