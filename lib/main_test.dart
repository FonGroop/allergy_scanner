// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/widgets.dart';
import 'package:flutter_driver/driver_extension.dart';

import 'app/app_dependencies.dart';
import 'data/services/app_environment.dart';
import 'ui/allergy_scanner_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  enableFlutterDriverExtension();
  final dependencies = await AppDependencies.create(
    environment: const AppEnvironment(
      name: 'integration',
      apiBaseUrl: '',
      firebaseEnabled: false,
    ),
  );
  runApp(AllergyScannerApp(dependencies: dependencies));
}
