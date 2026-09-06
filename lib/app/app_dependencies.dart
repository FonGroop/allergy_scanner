import '../data/repositories/auth_repositories.dart';
import '../data/repositories/profile_repositories.dart';
import '../data/repositories/scan_repositories.dart';
import '../data/services/app_environment.dart';
import '../data/services/account_service.dart';
import '../data/services/firebase_bootstrap.dart';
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
  });

  final AppEnvironment environment;
  final AuthRepository authRepository;
  final ProfileRepository profileRepository;
  final ScanRepository scanRepository;
  final OcrService ocrService;
  final AccountService? accountService;
  final RestrictionResolver? restrictionResolver;

  static Future<AppDependencies> create({AppEnvironment? environment}) async {
    final resolvedEnvironment = environment ?? AppEnvironment.fromDefines();
    final firebaseReady = await FirebaseBootstrap.initialize(
      resolvedEnvironment,
    );
    final authRepository = firebaseReady
        ? FirebaseAuthRepository()
        : LocalAuthRepository();
    final uid = await authRepository.ensureAnonymousSession();
    final profileRepository = firebaseReady
        ? FirestoreProfileRepository(uid: uid)
        : LocalProfileRepository();
    final localScanRepository = LocalScanRepository();
    final scanRepository = resolvedEnvironment.apiBaseUrl.isEmpty
        ? localScanRepository
        : RemoteScanRepository(
            baseUrl: resolvedEnvironment.apiBaseUrl,
            authRepository: authRepository,
            historyStore: firebaseReady
                ? FirestoreScanResultStore(uid: uid)
                : localScanRepository,
            includeProfileInRequest: !firebaseReady,
          );

    return AppDependencies(
      environment: resolvedEnvironment,
      authRepository: authRepository,
      profileRepository: profileRepository,
      scanRepository: scanRepository,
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
