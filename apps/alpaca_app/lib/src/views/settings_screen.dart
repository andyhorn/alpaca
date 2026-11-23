import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'web_proxy_editor.dart';
import 'web_search_editor.dart';

/// App-level settings: the web-fetch proxy on web, web-search keys elsewhere.
class SettingsScreen extends StatelessWidget {
  /// Creates the settings screen.
  const SettingsScreen({
    super.key,
    required this.onSaved,
    this.isWeb = kIsWeb,
  });

  /// Called after an editor saves, so the app rebuilds its dependencies.
  final VoidCallback onSaved;

  /// Whether to show the web editor instead of the native one; tests override
  /// it to exercise both.
  final bool isWeb;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          if (isWeb)
            WebProxyEditor(onSaved: onSaved)
          else
            WebSearchEditor(onSaved: onSaved),
        ],
      ),
    );
  }
}
