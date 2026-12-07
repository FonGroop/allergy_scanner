import '../models/allergy_models.dart';

abstract interface class ProfileRepository {
  Future<SafetyProfile?> loadPrimaryProfile();
  Future<void> savePrimaryProfile(SafetyProfile profile);
  Future<void> deletePrimaryProfile();

  /// Household members other than the account owner.
  Future<List<SafetyProfile>> loadMembers();
  Future<void> saveMember(SafetyProfile profile);
  Future<void> deleteMember(String id);
  Future<ConsentRecord?> loadConsent();
  Future<void> saveConsent(ConsentRecord consent);
}

abstract interface class ScanRepository {
  /// [household] lists the saved profiles a household scan is for; the
  /// [profile] is then their combined restrictions.
  Future<ScanResult> analyzeBarcode({
    required String barcode,
    required SafetyProfile profile,
    required String locale,
    List<CheckedPerson> household = const [],
  });

  Future<ScanResult> analyzeIngredients({
    required String text,
    required ScanSource source,
    required SafetyProfile profile,
    required bool userConfirmedCompleteLabel,
    required String locale,
    List<CheckedPerson> household = const [],
  });

  Future<List<ScanResult>> loadHistory();
  Future<void> deleteScan(String scanId);
  Future<void> deleteAllScans();
}

abstract interface class ScanResultStore {
  Future<void> saveResult(ScanResult result);
  Future<List<ScanResult>> loadHistory();
  Future<void> deleteScan(String scanId);
  Future<void> deleteAllScans();
}

abstract interface class OcrService {
  Future<OcrDocument> recognize(String imagePath);
}

/// How a signed-in account can sign in.
enum SignInMethod { email, google, apple }

/// What the signed-in account shows about itself; empty for a guest.
class AccountDetails {
  const AccountDetails({
    this.email,
    this.displayName,
    this.methods = const {},
    this.createdAt,
  });

  final String? email;
  final String? displayName;
  final Set<SignInMethod> methods;
  final DateTime? createdAt;
}

abstract interface class AuthRepository {
  Future<String> ensureAnonymousSession();
  bool get isAnonymous;
  AccountDetails get account;

  /// Emails a link to set a new password; only for email sign-in. Goes to
  /// [email] when given, for someone who cannot sign in, otherwise to the
  /// signed-in account's address.
  Future<void> sendPasswordReset({String? email});
  Future<String?> idToken();
  Future<String?> appCheckToken();
  Future<void> signOut();
  Future<void> createEmailPassword(String email, String password);
  Future<void> signInEmailPassword(String email, String password);
  Future<void> signInGoogle();
  Future<void> signInApple();
  Future<void> linkEmailPassword(String email, String password);
  Future<void> linkGoogle();
  Future<void> linkApple();
  Future<void> deleteAccount();
}

/// The SDK's locally restored account identity. Reading it never fetches a token.
abstract interface class AccountIdentity {
  String? get currentUid;
  Stream<String?> get uidChanges;
}
