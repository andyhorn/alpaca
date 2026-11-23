import 'package:material_ui/material_ui.dart';

import 'src/app.dart';
import 'src/app_dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final deps = await AppDependencies.create();
  runApp(AlpacaApp(deps: deps));
}
