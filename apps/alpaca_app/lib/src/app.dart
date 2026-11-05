import 'package:flutter/material.dart';

import 'app_dependencies.dart';
import 'router.dart';

/// The app root. Holds the composition root's dependencies in state so saving
/// new settings can rebuild them without a restart.
class AlpacaApp extends StatefulWidget {
  const AlpacaApp({super.key, required this.deps});

  final AppDependencies deps;

  @override
  State<AlpacaApp> createState() => _AlpacaAppState();
}

class _AlpacaAppState extends State<AlpacaApp> {
  late AppDependencies _deps = widget.deps;

  /// Rebuilds the app's dependencies after saved settings change.
  Future<void> _reloadDependencies() async {
    final deps = await AppDependencies.create();
    if (!mounted) return;
    setState(() => _deps = deps);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Alpaca',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6B4F36)),
      ),
      routerConfig: buildAppRouter(
        _deps,
        onDependenciesChanged: _reloadDependencies,
      ),
    );
  }
}
