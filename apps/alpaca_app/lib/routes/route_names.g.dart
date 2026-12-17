// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'route_names.dart';

// **************************************************************************
// SimpleRouteGenerator
// **************************************************************************

class RootRoute extends SimpleRoute {
  const RootRoute() : super('/');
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
