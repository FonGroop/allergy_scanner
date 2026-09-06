import 'package:flutter/material.dart';

import 'app/app_dependencies.dart';
import 'ui/allergy_scanner_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await AppDependencies.create();
  runApp(AllergyScannerApp(dependencies: dependencies));
}
