import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../app/app_dependencies.dart';
import 'app_router.dart';
import 'app_view_model.dart';
import 'core/localization/app_localizations.dart';
import 'core/theme/app_theme.dart';

class AllergyScannerApp extends StatefulWidget {
  const AllergyScannerApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<AllergyScannerApp> createState() => _AllergyScannerAppState();
}

class _AllergyScannerAppState extends State<AllergyScannerApp>
    with WidgetsBindingObserver {
  late final AppViewModel _viewModel;
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewModel = AppViewModel(widget.dependencies);
    _appRouter = AppRouter(_viewModel);
    _viewModel.initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _appRouter.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _viewModel.setForeground(true);
        if (_viewModel.hasDeviceHistory) unawaited(_viewModel.refreshOnline());
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        _viewModel.setForeground(false);
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => MaterialApp.router(
          title: 'Allergy Scanner',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(Brightness.light),
          darkTheme: AppTheme.build(Brightness.dark),
          locale: _viewModel.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: _appRouter.router,
        ),
      ),
    );
  }
}
