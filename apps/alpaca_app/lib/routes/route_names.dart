import 'package:simple_routes/simple_routes.dart';

part 'route_names.g.dart';

@Route('/')
abstract class Root {}

@Route('chat')
abstract class Chat {}

@Route('models')
abstract class Models {}

@Route('servers')
abstract class Servers {}
