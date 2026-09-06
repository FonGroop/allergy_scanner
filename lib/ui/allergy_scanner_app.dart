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

class _AllergyScannerAppState extends State<AllergyScannerApp> {
  late final AppViewModel _viewModel;
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _viewModel = AppViewModel(widget.dependencies);
    _appRouter = AppRouter(_viewModel);
    _viewModel.initialize();
  }

  @override
  void dispose() {
    _appRouter.dispose();
    _viewModel.dispose();
    super.dispose();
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
          theme: AppTheme.light(),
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
