import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import 'app_dependencies.dart';
import 'router.dart';

/// The app root. Holds the composition root's dependencies in a
/// [ValueNotifier] so a settings change (active-server switch, proxy edit)
/// can rebuild them without recreating the [GoRouter] — the current route
/// survives the reload (S10).
class AlpacaApp extends StatefulWidget {
  const AlpacaApp({super.key, required this.deps, this.depsFactory});

  final AppDependencies deps;

  /// Builds fresh dependencies when settings change; defaults to
  /// [AppDependencies.create]. Tests inject a factory that keeps the app
  /// hermetic (fake repositories, no network).
  @visibleForTesting
  final Future<AppDependencies> Function()? depsFactory;

  @override
  State<AlpacaApp> createState() => _AlpacaAppState();
}

class _AlpacaAppState extends State<AlpacaApp> {
  late final ValueNotifier<AppDependencies> _deps =
      ValueNotifier(widget.deps);
  late final GoRouter _router = buildAppRouter(_deps, _reloadDependencies);

  /// Bumped on every reload; a reload that finishes after a newer one has
  /// started is dropped, so overlapping settings changes can never apply
  /// out of order.
  int _reloadGeneration = 0;

  @override
  void dispose() {
    _router.dispose();
    _deps.dispose();
    super.dispose();
  }

  /// Rebuilds the app's dependencies after saved settings change. Swapping
  /// the notifier's value re-renders only the current route's builder; the
  /// router (and its navigation state) is untouched.
  Future<void> _reloadDependencies() async {
    final generation = ++_reloadGeneration;
    final factory = widget.depsFactory ?? AppDependencies.create;
    final deps = await factory();
    if (!mounted || generation != _reloadGeneration) return;
    _deps.value = deps;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Alpaca',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      routerConfig: _router,
    );
  }
}
