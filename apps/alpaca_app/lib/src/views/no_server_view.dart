import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Shown in place of the Models screen when no server is saved.
class NoServerView extends StatelessWidget {
  const NoServerView({super.key, required this.onGoToServers});

  /// Called when the user asks to add a server.
  final VoidCallback onGoToServers;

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
                onPressed: onGoToServers,
                child: const Text('Go to Servers'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
