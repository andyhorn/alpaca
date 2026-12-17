import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:models_presentation/models_presentation.dart';
import 'package:simple_routes/simple_routes.dart';
import 'package:servers_presentation/servers_presentation.dart';

import '../routes/route_names.dart';
import 'app_dependencies.dart';
import 'views/home_view.dart';
import 'views/no_server_view.dart';

/// Builds the app's [GoRouter] once, from [deps].
///
/// Each feature route reads the live dependencies through a
/// [ValueListenableBuilder] and keys its screen on the dependencies
/// instance: when [deps] is swapped after an active-server switch, the current
/// screen remounts with fresh repositories while the router (and the user's
/// position in it) stays put (S10).
GoRouter buildAppRouter(
  ValueListenable<AppDependencies> deps,
  VoidCallback onDependenciesChanged,
) {
  return GoRouter(
    initialLocation: const RootRoute().fullPath(),
    routes: [
      GoRoute(
        path: const RootRoute().path,
        builder: (context, state) => const HomeView(),
        routes: [
          GoRoute(
            path: const ModelsRoute().path,
            builder: (context, state) => _ModelsRoute(deps: deps),
          ),
          GoRoute(
            path: const ServersRoute().path,
            builder: (context, state) => _ServersRoute(
              deps: deps,
              onDependenciesChanged: onDependenciesChanged,
            ),
          ),
        ],
      ),
    ],
  );
}

class _ModelsRoute extends StatelessWidget {
  const _ModelsRoute({required this.deps});

  final ValueListenable<AppDependencies> deps;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppDependencies>(
      valueListenable: deps,
      builder: (context, value, _) {
        final repository = value.modelRepository;
        if (repository == null) {
          return NoServerView(
            onGoToServers: () => go(context, const ServersRoute()),
          );
        }
        return ModelsScreen(
          key: ValueKey(value),
          repository: repository,
          catalogRepository: value.catalogRepository,
        );
      },
    );
  }
}

class _ServersRoute extends StatelessWidget {
  const _ServersRoute({
    required this.deps,
    required this.onDependenciesChanged,
  });

  final ValueListenable<AppDependencies> deps;
  final VoidCallback onDependenciesChanged;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppDependencies>(
      valueListenable: deps,
      builder: (context, value, _) => ServersScreen(
        key: ValueKey(value),
        repository: value.serverRepository,
        onActiveChanged: onDependenciesChanged,
      ),
    );
  }
}

/// Navigates to [route] using the generated simple_routes type.
void go(BuildContext context, SimpleRoute route) => route.go(context);
