import 'package:go_router/go_router.dart';
import 'package:simple_routes/simple_routes.dart';

part 'route_names.g.dart';

@Route('/')
abstract class Root {}

@Route('chat', parent: Root)
abstract class Chat {}

@Route(':sessionId', parent: Chat)
abstract class ChatSession({@Path('sessionId') required final String id}) {}

@Route('models', parent: Root)
abstract class Models {}

@Route('servers', parent: Root)
abstract class Servers {}

@Route('settings', parent: Root)
abstract class Settings {}
