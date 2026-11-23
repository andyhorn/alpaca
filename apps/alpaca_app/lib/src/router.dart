import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:models_presentation/models_presentation.dart';
import 'package:simple_routes/simple_routes.dart';
import 'package:servers_presentation/servers_presentation.dart';
import 'package:uuid/uuid.dart';

import '../routes/route_names.dart';
import 'app_dependencies.dart';
import 'system_prompt_resolver.dart';
import 'views/home_view.dart';
import 'views/settings_screen.dart';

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
        routes: [
          GoRoute(
            path: const ChatRoute().path,
            builder: (context, state) => _ChatSessionsRoute(deps: deps),
            routes: [
              GoRoute(
                path: const ChatSessionRoute().path,
                builder: (context, state) => _ChatSessionScreenRoute(
                  deps: deps,
                  sessionId: ChatSessionRouteData.fromState(state).id,
                ),
              ),
            ],
          ),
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
          GoRoute(
            path: const SettingsRoute().path,
            builder: (context, state) =>
                _SettingsRoute(onDependenciesChanged: onDependenciesChanged),
          ),
        ],
      ),
    ],
  );
}

class _ChatSessionsRoute extends StatelessWidget {
  const _ChatSessionsRoute({required this.deps});

  final ValueListenable<AppDependencies> deps;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppDependencies>(
      valueListenable: deps,
      builder: (context, value, _) => ChatSessionsScreen(
        key: ValueKey(value),
        repository: value.chatRepository,
        onOpenSession: (id) =>
            ChatSessionRoute().go(context, data: ChatSessionRouteData(id: id)),
      ),
    );
  }
}

class _ChatSessionScreenRoute extends StatelessWidget {
  const _ChatSessionScreenRoute({required this.deps, required this.sessionId});

  final ValueListenable<AppDependencies> deps;
  final String sessionId;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppDependencies>(
      valueListenable: deps,
      builder: (context, value, _) => ChatScreen(
        // Without the id in the key, moving between sessions reuses the
        // element and the bloc keeps the old session.
        key: ValueKey((value, sessionId)),
        repository: value.chatRepository,
        tools: value.chatTools,
        sessionId: sessionId,
        resolveSystemPrompt: systemPromptResolverFor(value.serverRepository),
        onNewChat: () => ChatSessionRoute().go(
          context,
          data: ChatSessionRouteData(id: const Uuid().v4()),
        ),
      ),
    );
  }
}

class _ModelsRoute extends StatelessWidget {
  const _ModelsRoute({required this.deps});

  final ValueListenable<AppDependencies> deps;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppDependencies>(
      valueListenable: deps,
      builder: (context, value, _) =>
          ModelsScreen(
            key: ValueKey(value),
            repository: value.modelRepository,
            catalogRepository: value.catalogRepository,
          ),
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
        onOpenPrompts: (serverId) => showSystemPromptSettingsDialog(
          context,
          repository: value.serverRepository,
          serverId: serverId,
        ),
      ),
    );
  }
}

class _SettingsRoute extends StatelessWidget {
  const _SettingsRoute({required this.onDependenciesChanged});

  final VoidCallback onDependenciesChanged;

  @override
  Widget build(BuildContext context) {
    return SettingsScreen(onSaved: onDependenciesChanged);
  }
}

/// Navigates to [route] using the generated simple_routes type.
void go(BuildContext context, SimpleRoute route) => route.go(context);
