// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'route_names.dart';

// **************************************************************************
// SimpleRouteGenerator
// **************************************************************************

class RootRoute extends SimpleRoute {
  const RootRoute() : super('/');
}

class ChatRoute extends SimpleRoute implements ChildRoute<RootRoute> {
  const ChatRoute() : super('chat');

  @override
  RootRoute get parent => const RootRoute();
}

class ChatSessionRouteData implements SimpleRouteData {
  const ChatSessionRouteData({required this.id});

  factory ChatSessionRouteData.fromState(GoRouterState state) =>
      ChatSessionRouteData(id: state.pathParameters['sessionId']!);

  final String id;

  @override
  Map<String, String> get parameters => {'sessionId': id};

  @override
  Map<String, String?> get query => {};

  @override
  Object? get extra => null;
}

class ChatSessionRoute extends SimpleDataRoute<ChatSessionRouteData>
    implements ChildRoute<ChatRoute> {
  const ChatSessionRoute() : super(':sessionId');

  @override
  ChatRoute get parent => const ChatRoute();
}

class ModelsRoute extends SimpleRoute implements ChildRoute<RootRoute> {
  const ModelsRoute() : super('models');

  @override
  RootRoute get parent => const RootRoute();
}

class ServersRoute extends SimpleRoute implements ChildRoute<RootRoute> {
  const ServersRoute() : super('servers');

  @override
  RootRoute get parent => const RootRoute();
}

class SettingsRoute extends SimpleRoute implements ChildRoute<RootRoute> {
  const SettingsRoute() : super('settings');

  @override
  RootRoute get parent => const RootRoute();
}
