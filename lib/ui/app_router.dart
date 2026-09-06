import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/models/allergy_models.dart';
import 'app_view_model.dart';
import 'core/widgets/app_shell.dart';
import 'core/motion/tab_crossfade.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/result/result_screen.dart';
import 'features/scan/barcode_scanner_screen.dart';
import 'features/scan/ingredient_scanner_screen.dart';
import 'features/scan/scan_view_model.dart';

class AppRouter {
  AppRouter(this.viewModel)
    : router = GoRouter(
        initialLocation: '/loading',
        refreshListenable: viewModel,
        redirect: (context, state) {
          if (viewModel.loadState == AppLoadState.loading) {
            return state.matchedLocation == '/loading' ? null : '/loading';
          }
          if (viewModel.loadState == AppLoadState.failure) return '/error';
          if (!viewModel.hasConsent) {
            return state.matchedLocation == '/onboarding'
                ? null
                : '/onboarding';
          }
          if (!viewModel.hasProfile) {
            return state.matchedLocation == '/profile-setup'
                ? null
                : '/profile-setup';
          }
          if ({
            '/loading',
            '/onboarding',
            '/profile-setup',
            '/error',
          }.contains(state.matchedLocation)) {
            return '/home';
          }
          return null;
        },
        routes: [
          GoRoute(path: '/loading', builder: (_, _) => const _LoadingScreen()),
          GoRoute(path: '/error', builder: (_, _) => const _ErrorScreen()),
          GoRoute(
            path: '/onboarding',
            builder: (_, _) => const OnboardingScreen(),
          ),
          GoRoute(
            path: '/profile-setup',
            builder: (_, _) => const ProfileEditorScreen(isOnboarding: true),
          ),
          StatefulShellRoute(
            builder: (_, _, shell) => AppShell(navigationShell: shell),
            navigatorContainerBuilder: (_, shell, children) =>
                TabCrossfade(index: shell.currentIndex, children: children),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/history',
                    builder: (_, _) => const HistoryScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/profile',
                    builder: (_, _) => const ProfileScreen(),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/profile/edit',
            builder: (_, _) => const ProfileEditorScreen(),
          ),
          GoRoute(
            path: '/scan/barcode',
            builder: (context, _) => ChangeNotifierProvider(
              create: (_) => ScanViewModel(
                repository: viewModel.dependencies.scanRepository,
                profile: viewModel.profile!,
              ),
              child: BarcodeScannerScreen(
                enableLiveScanner:
                    viewModel.dependencies.environment.name != 'test',
              ),
            ),
          ),
          GoRoute(
            path: '/scan/ingredients',
            builder: (context, _) => ChangeNotifierProvider(
              create: (_) => ScanViewModel(
                repository: viewModel.dependencies.scanRepository,
                profile: viewModel.profile!,
              ),
              child: IngredientScannerScreen(
                ocrService: viewModel.dependencies.ocrService,
                enableImagePicker:
                    viewModel.dependencies.environment.name != 'test',
              ),
            ),
          ),
          GoRoute(
            path: '/result',
            builder: (_, state) =>
                ResultScreen(result: state.extra! as ScanResult),
          ),
        ],
      );

  final AppViewModel viewModel;
  final GoRouter router;

  void dispose() => router.dispose();
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Text(
        context.watch<AppViewModel>().error ?? 'Initialization failed',
      ),
    ),
  );
}
