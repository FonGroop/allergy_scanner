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

abstract interface class AuthRepository {
  Future<String> ensureAnonymousSession();
  bool get isAnonymous;
  String? get email;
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
