import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter/foundation.dart' show kIsWeb, ValueListenable;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:models_presentation/models_presentation.dart';
import 'package:simple_routes/simple_routes.dart';
import 'package:servers_presentation/servers_presentation.dart';

import '../routes/route_names.dart';
import 'app_dependencies.dart';
import 'views/home_view.dart';
import 'views/web_proxy_editor.dart';

/// Builds the app's [GoRouter] once, from [deps].
///
/// Each feature route reads the live dependencies through a
/// [ValueListenableBuilder] and keys its screen on the dependencies
/// instance: when [deps] is swapped after a settings change, the current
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
      ),
      GoRoute(
        path: const ChatRoute().path,
        builder: (context, state) => ValueListenableBuilder<AppDependencies>(
          valueListenable: deps,
          builder: (context, value, _) => ChatScreen(
            key: ValueKey(value),
            repository: value.chatRepository,
            tools: value.chatTools,
          ),
        ),
      ),
      GoRoute(
        path: const ModelsRoute().path,
        builder: (context, state) => ValueListenableBuilder<AppDependencies>(
          valueListenable: deps,
          builder: (context, value, _) => ModelsScreen(
            key: ValueKey(value),
            repository: value.modelRepository,
          ),
        ),
      ),
      GoRoute(
        path: const ServersRoute().path,
        builder: (context, state) => ValueListenableBuilder<AppDependencies>(
          valueListenable: deps,
          builder: (context, value, _) => ServersScreen(
            key: ValueKey(value),
            repository: value.serverRepository,
            onActiveChanged: onDependenciesChanged,
            // S11: the web-fetch proxy setting rides along in a footer
            // slot, web only.
            footer: kIsWeb
                ? WebProxyEditor(onSaved: onDependenciesChanged)
                : null,
          ),
        ),
      ),
    ],
  );
}

/// Navigates to [route] using the generated simple_routes type.
void go(BuildContext context, SimpleRoute route) => route.go(context);
