import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../routes/route_names.dart';
import '../router.dart';

/// Shown in place of the Models screen when no server is saved.
class NoServerView extends StatelessWidget {
  const NoServerView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Models')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.dns_outlined,
                size: 48,
                color: AppColors.getTextTertiaryColor(theme.brightness),
              ),
              const SizedBox(height: 12),
              Text(
                'Add an LM Studio server to manage its models',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => go(context, const ServersRoute()),
                child: const Text('Go to Servers'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
