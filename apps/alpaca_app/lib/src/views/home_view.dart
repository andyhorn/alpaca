import 'package:flutter/material.dart';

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
            tooltip: 'Server settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => go(context, const ServersRoute()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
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
            subtitle: 'Manage Ollama connections',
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

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
