import 'package:material_ui/material_ui.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:ui_kit/ui_kit.dart';

import 'backend_selector.dart';
import 'connection_summary.dart';

/// Adds or edits a server profile, with an inline connection test (S7):
/// the Test button reports latency (and version, when the backend has one),
/// or the failure, without requiring the save. The backend type is chosen
/// on add and read-only on edit.
class ServerEditDialog extends StatefulWidget {
  const ServerEditDialog({
    super.key,
    this.profile,
    required this.onTest,
    required this.onSubmitted,
  });

  /// The profile being edited; null when adding a new one.
  final ServerProfile? profile;

  /// Pings the [backendType] server at [url] for the inline test.
  final Future<ConnectionTest> Function(String url, BackendType backendType)
  onTest;

  /// Called with the validated name, URL and backend type when the user
  /// saves.
  final void Function(String name, String url, BackendType backendType)
  onSubmitted;

  /// Shows the dialog for [profile] (add when null).
  static Future<void> show(
    BuildContext context, {
    required ServerProfile? profile,
    required Future<ConnectionTest> Function(
      String url,
      BackendType backendType,
    )
    onTest,
    required void Function(String name, String url, BackendType backendType)
    onSubmitted,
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
  BackendType _backendType = .lmStudio;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    if (profile case final profile?) {
      _nameController.text = profile.name;
      _urlController.text = profile.url;
      _backendType = profile.backendType;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  /// The URL validation rule shared with the repository's seeding (S7):
  /// the predicate lives in the domain, the error copy here.
  String? _validateUrl(String value) {
    return isValidServerUrl(value)
        ? null
        : 'Enter an absolute http(s) address, e.g. ${_backendType.defaultUrl}';
  }

  /// The URL field's text without a pasted `/v1`, written back so the user
  /// sees what is tested and saved.
  String _normalizedUrl() {
    final url = stripV1Suffix(_urlController.text);
    _urlController.text = url;
    return url;
  }

  void _selectBackend(BackendType next) {
    if (next == _backendType) return;
    setState(() {
      _urlController.text = urlAfterBackendSwitch(
        current: _urlController.text,
        from: _backendType,
        to: next,
      );
      _backendType = next;
      _urlError = null;
      _lastResult = null;
    });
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
      final result = await widget.onTest(url, _backendType);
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
    widget.onSubmitted(name, url, _backendType);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _lastResult;
    final backendType = _backendType;
    return AlertDialog(
      contentPadding: AppSpacing.dialogContent,
      title: Text(widget.profile == null ? 'Add server' : 'Edit server'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BackendSelector(
              value: backendType,
              onChanged: widget.profile == null ? _selectBackend : null,
              enabled: !_testing,
            ),
            const SizedBox(height: 16),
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
                hintText: backendType.defaultUrl,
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
                    Text(connectionSummary(test, backendType)),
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
