import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../router.dart';
import '../../routes/route_names.dart';

/// The app's home screen: entry points to features.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alpaca'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => go(context, const SettingsRoute()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        children: [
          _FeatureTile(
            title: 'Chat',
            subtitle: 'Talk to a model',
            onTap: () => go(context, const ChatRoute()),
          ),
          _FeatureTile(
            title: 'Models',
            subtitle: 'Browse, pull, and delete models',
            onTap: () => go(context, const ModelsRoute()),
          ),
          _FeatureTile(
            title: 'Servers',
            subtitle: 'Manage server connections',
            onTap: () => go(context, const ServersRoute()),
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  static const double _tileHeight = 80;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minTileHeight: _tileHeight,
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
