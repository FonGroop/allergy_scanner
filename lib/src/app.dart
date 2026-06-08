import 'package:flutter/material.dart';

import 'services/app_services.dart';
import 'theme/app_theme.dart';
import 'ui/home_screen.dart';

class AllergyScannerApp extends StatelessWidget {
  const AllergyScannerApp({
    super.key,
    this.services,
    this.enableLiveScanner = true,
    this.enableImagePicker = true,
  });

  final AppServices? services;
  final bool enableLiveScanner;
  final bool enableImagePicker;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Allergy Scanner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: HomeScreen(
        services: services ?? AppServices.defaultServices(),
        enableLiveScanner: enableLiveScanner,
        enableImagePicker: enableImagePicker,
      ),
    );
  }
}
