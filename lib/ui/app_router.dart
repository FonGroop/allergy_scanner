import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/models/allergy_models.dart';
import '../domain/models/scan_failure.dart';
import 'app_view_model.dart';
import 'core/localization/app_localizations.dart';
import 'core/motion/tab_crossfade.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_shell.dart';
import 'core/widgets/brand_wordmark.dart';
import 'core/widgets/label_viewfinder.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/profile/account_upgrade_card.dart';
import 'features/profile/profile_screen.dart';
import 'features/result/result_screen.dart';
import 'features/scan/barcode_scanner_screen.dart';
import 'features/scan/ingredient_scanner_screen.dart';
import 'features/scan/scan_view_model.dart';
import 'route_extra_codec.dart';

class AppRouter {
  AppRouter(this.viewModel)
    : router = GoRouter(
        initialLocation: '/loading',
        extraCodec: const RouteExtraCodec(),
        refreshListenable: viewModel,
        redirect: (context, state) {
          if (viewModel.loadState == AppLoadState.loading) {
            return state.matchedLocation == '/loading' ? null : '/loading';
          }
          if (viewModel.loadState == AppLoadState.failure) {
            return state.matchedLocation == '/error' ? null : '/error';
          }
          if (viewModel.loadState == AppLoadState.signedOut) {
            return state.matchedLocation == '/sign-in' ? null : '/sign-in';
          }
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
            '/sign-in',
          }.contains(state.matchedLocation)) {
            return '/home';
          }
          return null;
        },
        routes: [
          GoRoute(
            path: '/sign-in',
            builder: (context, _) => Scaffold(
              body: SafeArea(
                child: ListView(
                  padding: AppTheme.pageInsets(context, top: 28, maxWidth: 460),
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppTheme.viewfinder,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.fromLTRB(18, 16, 18, 2),
                        child: Column(
                          children: [
                            BrandWordmark(foreground: Colors.white),
                            LabelViewfinder(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    AccountUpgradeCard(viewModel: viewModel, signingIn: true),
                  ],
                ),
              ),
            ),
          ),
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
            path: '/profile/member/:id',
            builder: (_, state) => ProfileEditorScreen(
              key: ValueKey('member-${state.pathParameters['id']}'),
              memberId: state.pathParameters['id'],
            ),
          ),
          GoRoute(
            path: '/scan/barcode',
            builder: (context, _) => ChangeNotifierProvider(
              create: (_) => ScanViewModel(
                repository: viewModel.dependencies.scanRepository,
                profile: viewModel.scanProfile!,
                people: viewModel.isHousehold
                    ? viewModel.selectedPeople
                    : const [],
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
                repository:
                    viewModel.dependencies.localLabelRepository ??
                    viewModel.dependencies.scanRepository,
                profile: viewModel.scanProfile!,
                people: viewModel.isHousehold
                    ? viewModel.selectedPeople
                    : const [],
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
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Semantics(
        label: context.l10n.text('processing'),
        child: const CircularProgressIndicator(),
      ),
    ),
  );
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen();

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AppViewModel>();
    final l10n = context.l10n;
    final messageKey = switch (viewModel.error) {
      ScanFailureKind.networkUnavailable || ScanFailureKind.scanTimeout
          when viewModel.hasDeviceHistory =>
        'connectForSetup',
      ScanFailureKind.scanTimeout => 'startupTimeout',
      ScanFailureKind.authenticationFailed => 'startupAuthenticationFailed',
      final error? => error.name,
      null => 'unexpectedFailure',
    };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 40),
                  const SizedBox(height: 16),
                  Text(
                    l10n.text('startupFailed'),
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.text(messageKey), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: viewModel.loadState == AppLoadState.loading
                        ? null
                        : viewModel.initialize,
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.text('retry')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
