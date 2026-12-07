import 'package:flutter/foundation.dart';

import '../data/repositories/auth_repositories.dart';
import '../data/repositories/device_scan_store.dart';
import '../data/repositories/history_sync.dart';
import '../data/repositories/profile_repositories.dart';
import '../data/repositories/scan_repositories.dart';
import '../data/services/app_environment.dart';
import '../data/services/account_service.dart';
import '../data/services/backend_client.dart';
import '../data/services/firebase_bootstrap.dart';
import '../data/services/label_correction_service.dart';
import '../data/services/native_ocr_service.dart';
import '../data/services/restriction_resolver.dart';
import '../domain/repositories/repositories.dart';

class AppDependencies {
  const AppDependencies({
    required this.environment,
    required this.authRepository,
    required this.profileRepository,
    required this.scanRepository,
    required this.ocrService,
    this.accountService,
    this.restrictionResolver,
    this.deviceData,
    this.historySync,
    this.localLabelRepository,
    this.labelCorrections,
  });

  final AppEnvironment environment;
  final AuthRepository authRepository;
  final ProfileRepository profileRepository;
  final ScanRepository scanRepository;
  final OcrService ocrService;
  final AccountService? accountService;
  final RestrictionResolver? restrictionResolver;
  final DeviceScanStore? deviceData;

  /// Keeps [deviceData]'s scans in step with the account's other devices.
  /// Present whenever [deviceData] is.
  final HistorySync? historySync;
  final ScanRepository? localLabelRepository;
  final LabelCorrectionService? labelCorrections;

  static Future<AppDependencies> create({AppEnvironment? environment}) async {
    final resolvedEnvironment = environment ?? AppEnvironment.fromDefines();
    if (!{'development', 'test'}.contains(resolvedEnvironment.name) &&
        (resolvedEnvironment.apiBaseUrl.isEmpty ||
            !resolvedEnvironment.firebaseEnabled)) {
      throw StateError(
        'Hosted mode requires API_BASE_URL and Firebase sign-in configuration.',
      );
    }
    final firebaseReady = await FirebaseBootstrap.initialize(
      resolvedEnvironment,
    );
    final serverData =
        firebaseReady && resolvedEnvironment.apiBaseUrl.isNotEmpty;
    final firebaseAuth = serverData ? FirebaseAuthRepository() : null;
    final AuthRepository authRepository = firebaseAuth ?? LocalAuthRepository();
    final mobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final deviceData = serverData && mobile && firebaseAuth != null
        ? DeviceScanStore(
            identity: firebaseAuth,
            server: resolvedEnvironment.apiBaseUrl,
          )
        : null;
    if (firebaseAuth != null) {
      // Firebase emits the initial event after restoring the saved session.
      await firebaseAuth.uidChanges.first;
    } else {
      await authRepository.ensureAnonymousSession();
    }
    final backendClient = BackendClient(
      baseUrl: resolvedEnvironment.apiBaseUrl,
      authRepository: authRepository,
    );
    final profileRepository = serverData
        ? RemoteProfileRepository(client: backendClient)
        : LocalProfileRepository();
    final localScanRepository = LocalScanRepository();
    final scanRepository = resolvedEnvironment.apiBaseUrl.isEmpty
        ? localScanRepository
        : RemoteScanRepository(
            baseUrl: resolvedEnvironment.apiBaseUrl,
            authRepository: authRepository,
            historyStore: serverData
                ? RemoteScanResultStore(client: backendClient)
                : localScanRepository,
            includeProfileInRequest: !firebaseReady,
          );

    return AppDependencies(
      environment: resolvedEnvironment,
      authRepository: authRepository,
      profileRepository: profileRepository,
      scanRepository: scanRepository,
      deviceData: deviceData,
      historySync: deviceData == null
          ? null
          : HistorySync(device: deviceData, client: backendClient),
      localLabelRepository: deviceData == null
          ? null
          : LocalScanRepository(historyStore: deviceData),
      labelCorrections: deviceData == null
          ? null
          : LabelCorrectionService(backendClient),
      // Labels are read on the device. On the public label photos ML Kit found
      // 166 of 169 allergens versus 108 for the server's Tesseract.
      ocrService: NativeOcrService(),
      accountService: resolvedEnvironment.apiBaseUrl.isEmpty
          ? null
          : AccountService(
              baseUrl: resolvedEnvironment.apiBaseUrl,
              authRepository: authRepository,
            ),
      restrictionResolver: resolvedEnvironment.apiBaseUrl.isEmpty
          ? null
          : RestrictionResolver(
              baseUrl: resolvedEnvironment.apiBaseUrl,
              authRepository: authRepository,
            ),
    );
  }
}
