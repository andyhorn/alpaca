import 'package:chat_presentation/chat_presentation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:models_presentation/models_presentation.dart';
import 'package:simple_routes/simple_routes.dart';

import '../routes/route_names.dart';
import 'app_dependencies.dart';
import 'views/home_view.dart';

GoRouter buildAppRouter(
  AppDependencies deps, {
  VoidCallback? onDependenciesChanged,
}) {
  return GoRouter(
    initialLocation: const RootRoute().fullPath(),
    routes: [
      GoRoute(
        path: const RootRoute().path,
        builder: (context, state) =>
            HomeView(onDependenciesChanged: onDependenciesChanged),
      ),
      GoRoute(
        path: const ChatRoute().path,
        builder: (context, state) => ChatScreen(
          repository: deps.chatRepository,
          tools: deps.chatTools,
        ),
      ),
      GoRoute(
        path: const ModelsRoute().path,
        builder: (context, state) =>
            ModelsScreen(repository: deps.modelRepository),
      ),
    ],
  );
}

/// Navigates to [route] using the generated simple_routes type.
void go(BuildContext context, SimpleRoute route) => route.go(context);
