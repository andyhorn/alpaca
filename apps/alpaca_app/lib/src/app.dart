import 'package:flutter/material.dart';

import 'app_dependencies.dart';
import 'router.dart';

class AlpacaApp extends StatelessWidget {
  const AlpacaApp({super.key, required this.deps});

  final AppDependencies deps;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Alpaca',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6B4F36)),
      ),
      routerConfig: buildAppRouter(deps),
    );
  }
}
