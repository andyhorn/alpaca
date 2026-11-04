import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:simple_routes/simple_routes.dart';

import '../routes/route_names.dart';
import 'app_dependencies.dart';
import 'views/chat_stub_view.dart';
import 'views/home_view.dart';

GoRouter buildAppRouter(AppDependencies deps) {
  return GoRouter(
    initialLocation: const RootRoute().fullPath(),
    routes: [
      GoRoute(
        path: const RootRoute().path,
        builder: (context, state) => const HomeView(),
      ),
      GoRoute(
        path: const ChatRoute().path,
        builder: (context, state) => const ChatStubView(),
      ),
    ],
  );
}

/// Navigates to [route] using the generated simple_routes type.
void go(BuildContext context, SimpleRoute route) => route.go(context);
