import 'package:flutter/material.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:ui_kit/ui_kit.dart';

import 'connection_summary.dart';

/// Adds or edits a server profile, with an inline connection test (S7):
/// the Test button reports latency, or the failure, without requiring the
/// save.
class ServerEditDialog extends StatefulWidget {
  const ServerEditDialog({
    super.key,
    this.profile,
    required this.onTest,
    required this.readToken,
    required this.onSubmitted,
  });

  /// The profile being edited; null when adding a new one.
  final ServerProfile? profile;

  /// Pings the server at [url] for the inline test, sending [token] when it
  /// is not empty.
  final Future<ConnectionTest> Function(String url, String token) onTest;

  /// The saved API token of the profile [id], to pre-fill the token field.
  final Future<String?> Function(String id) readToken;

  /// Called with the validated name and URL when the user saves.
  ///
  /// The token is null when editing and the user left the token field
  /// alone, so the saved token stays; an empty string removes it.
  final void Function(String name, String url, String? token) onSubmitted;

  /// Shows the dialog for [profile] (add when null).
  static Future<void> show(
    BuildContext context, {
    required ServerProfile? profile,
    required Future<ConnectionTest> Function(String url, String token) onTest,
    required Future<String?> Function(String id) readToken,
    required void Function(String name, String url, String? token) onSubmitted,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => ServerEditDialog(
        profile: profile,
        onTest: onTest,
        readToken: readToken,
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
  final _tokenController = TextEditingController();
  bool _tokenTouched = false;
  bool _showToken = false;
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
      _prefillToken(profile.id);
    }
  }

  Future<void> _prefillToken(String id) async {
    final token = await widget.readToken(id);
    if (!mounted || _tokenTouched || token == null) return;
    _tokenController.text = token;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  /// The URL validation rule (S7): the predicate lives in the domain, the
  /// error copy here.
  String? _validateUrl(String value) {
    return isValidServerUrl(value)
        ? null
        : 'Enter a host name or address, e.g. bigmac.local';
  }

  /// The URL field's text as it is tested and saved (scheme, port and any
  /// pasted `/v1` handled), written back so the user sees it.
  String _normalizedUrl() {
    final url = normalizeServerUrl(_urlController.text);
    _urlController.text = url;
    return url;
  }

  Future<void> _test() async {
    final url = _normalizedUrl();
    if (_validateUrl(url) case final error?) {
      setState(() => _urlError = error);
      return;
    }
    setState(() {
      _testing = true;
      _lastResult = null;
    });
    try {
      final result = await widget.onTest(url, _tokenController.text.trim());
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
    final url = _normalizedUrl();
    final urlError = _validateUrl(url);
    setState(() {
      _nameError = name.isEmpty ? 'Enter a name' : null;
      _urlError = urlError;
    });
    if (_nameError != null || _urlError != null) return;
    Navigator.of(context).pop();
    final editingUntouched = widget.profile != null && !_tokenTouched;
    final token = editingUntouched ? null : _tokenController.text.trim();
    widget.onSubmitted(name, url, token);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _lastResult;
    return AlertDialog(
      contentPadding: AppSpacing.dialogContent,
      title: Text(widget.profile == null ? 'Add server' : 'Edit server'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              style: Theme.of(context).textTheme.bodyMedium,
              key: const Key('server-name-field'),
              controller: _nameController,
              decoration: AppInputDecorations.outlined(
                theme.colorScheme,
                isDense: false,
                labelText: 'Name',
                hintText: 'Home server',
                errorText: _nameError,
              ),
              textInputAction: TextInputAction.next,
              autocorrect: false,
            ),
            const SizedBox(height: 16),
            TextField(
              style: Theme.of(context).textTheme.bodyMedium,
              key: const Key('server-url-field'),
              controller: _urlController,
              decoration: AppInputDecorations.outlined(
                theme.colorScheme,
                isDense: false,
                labelText: 'Server URL',
                hintText: 'bigmac.local or 192.168.1.20',
                errorText: _urlError,
              ),
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              onSubmitted: (_) => _test(),
            ),
            const SizedBox(height: 16),
            TextField(
              style: Theme.of(context).textTheme.bodyMedium,
              key: const Key('server-token-field'),
              controller: _tokenController,
              decoration:
                  AppInputDecorations.outlined(
                    theme.colorScheme,
                    isDense: false,
                    labelText: 'API token (optional)',
                    helperText: 'Only needed if Require Authentication is on',
                  ).copyWith(
                    suffixIcon: IconButton(
                      key: const Key('server-token-toggle'),
                      tooltip: _showToken ? 'Hide token' : 'Show token',
                      icon: Icon(
                        _showToken ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () => setState(() => _showToken = !_showToken),
                    ),
                  ),
              obscureText: !_showToken,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onChanged: (_) => _tokenTouched = true,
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
                    Text(connectionSummary(test)),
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
        FilledButton(
          key: const Key('server-test-button'),
          style: AppButtonStyles.secondary(Theme.of(context).colorScheme),
          onPressed: _testing ? null : _test,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_testing) ...[
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
              ],
              const Text('Test'),
            ],
          ),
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
