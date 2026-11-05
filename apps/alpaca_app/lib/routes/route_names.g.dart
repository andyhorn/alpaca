// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'route_names.dart';

// **************************************************************************
// SimpleRouteGenerator
// **************************************************************************

class RootRoute extends SimpleRoute {
  const RootRoute() : super('/');
}

class ChatRoute extends SimpleRoute {
  const ChatRoute() : super('chat');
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

class ChatSessionRoute extends SimpleDataRoute<ChatSessionRouteData> {
  const ChatSessionRoute() : super('chat/:sessionId');
}

class ModelsRoute extends SimpleRoute {
  const ModelsRoute() : super('models');
}

class ServersRoute extends SimpleRoute {
  const ServersRoute() : super('servers');
}
