import 'package:simple_routes/simple_routes.dart';

part 'route_names.g.dart';

@Route('/')
abstract class Root {}

@Route('models', parent: Root)
abstract class Models {}

@Route('servers', parent: Root)
abstract class Servers {}
