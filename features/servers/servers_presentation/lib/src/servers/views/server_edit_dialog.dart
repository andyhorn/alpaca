import 'package:flutter/material.dart';
import 'package:servers_domain/servers_domain.dart';

/// Adds or edits a server profile, with an inline connection test (S7):
/// the Test button reports version + latency, or the failure, without
/// requiring the save.
class ServerEditDialog extends StatefulWidget {
  const ServerEditDialog({
    super.key,
    this.profile,
    required this.onTest,
    required this.onSubmitted,
  });

  /// The profile being edited; null when adding a new one.
  final ServerProfile? profile;

  /// Pings the Ollama server at [url] for the inline test.
  final Future<ConnectionTest> Function(String url) onTest;

  /// Called with the validated name/URL when the user saves.
  final void Function(String name, String url) onSubmitted;

  /// Shows the dialog for [profile] (add when null).
  static Future<void> show(
    BuildContext context, {
    required ServerProfile? profile,
    required Future<ConnectionTest> Function(String url) onTest,
    required void Function(String name, String url) onSubmitted,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => ServerEditDialog(
        profile: profile,
        onTest: onTest,
        onSubmitted: onSubmitted,
      ),
    );
  }

  @override
  State<ServerEditDialog> createState() => _ServerEditDialogState();
}

class _ServerEditDialogState extends State<ServerEditDialog> {
  final _nameController = TextEditingController();
  final _urlController = TextEditingController();
  String? _nameError;
  String? _urlError;
  bool _testing = false;
  ConnectionTest? _lastResult;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    if (profile case final profile?) {
      _nameController.text = profile.name;
      _urlController.text = profile.url;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  /// The URL validation rules from today's settings dialog: an absolute
  /// http(s) address with a non-empty host (S7).
  String? _validateUrl(String value) {
    final trimmed = value.trim();
    final parsed = Uri.tryParse(trimmed);
    if (trimmed.isEmpty ||
        parsed == null ||
        parsed.host.isEmpty ||
        (parsed.scheme != 'http' && parsed.scheme != 'https')) {
      return 'Enter an absolute http(s) address, e.g. http://localhost:11434';
    }
    return null;
  }

  Future<void> _test() async {
    final url = _urlController.text.trim();
    if (_validateUrl(url) case final error?) {
      setState(() => _urlError = error);
      return;
    }
    setState(() {
      _testing = true;
      _lastResult = null;
    });
    try {
      final result = await widget.onTest(url);
      if (!mounted) return;
      setState(() {
        _testing = false;
        _lastResult = result;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _lastResult = ConnectionTest.failure(
          'The connection test failed. Check the address and try again.',
        );
      });
    }
  }

  void _save() {
    final name = _nameController.text.trim();
    final url = _urlController.text.trim();
    final urlError = _validateUrl(url);
    setState(() {
      _nameError = name.isEmpty ? 'Enter a name' : null;
      _urlError = urlError;
    });
    if (_nameError != null || _urlError != null) return;
    Navigator.of(context).pop();
    widget.onSubmitted(name, url);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _lastResult;
    return AlertDialog(
      title: Text(widget.profile == null ? 'Add server' : 'Edit server'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('server-name-field'),
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Name',
                hintText: 'Home server',
                errorText: _nameError,
              ),
              textInputAction: TextInputAction.next,
              autocorrect: false,
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('server-url-field'),
              controller: _urlController,
              decoration: InputDecoration(
                labelText: 'Ollama server URL',
                hintText: 'http://localhost:11434',
                errorText: _urlError,
              ),
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              onSubmitted: (_) => _test(),
            ),
            if (_testing)
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 12, 4, 0),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text('Testing…'),
                  ],
                ),
              )
            else if (result case final test? when test.reachable)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Ollama ${test.version} · '
                      '${test.latency?.inMilliseconds ?? 0} ms',
                    ),
                  ],
                ),
              )
            else if (result case final test?)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 16,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: Text(test.error ?? 'Connection failed')),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        OutlinedButton.icon(
          key: const Key('server-test-button'),
          onPressed: _testing ? null : _test,
          icon: _testing
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.wifi),
          label: const Text('Test'),
        ),
        FilledButton(
          key: const Key('server-save-button'),
          onPressed: _testing ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
