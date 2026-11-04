import 'package:flutter/material.dart';

import 'src/app.dart';
import 'src/app_dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final deps = await AppDependencies.create();
  runApp(AlpacaApp(deps: deps));
}
