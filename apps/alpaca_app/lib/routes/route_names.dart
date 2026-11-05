import 'package:go_router/go_router.dart';
import 'package:simple_routes/simple_routes.dart';

part 'route_names.g.dart';

@Route('/')
abstract class Root {}

@Route('chat')
abstract class Chat {}

@Route('chat/:sessionId')
abstract class ChatSession({@Path('sessionId') required final String id}) {}

@Route('models')
abstract class Models {}

@Route('servers')
abstract class Servers {}
