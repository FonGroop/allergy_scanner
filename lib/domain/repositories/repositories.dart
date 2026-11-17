import '../models/allergy_models.dart';

abstract interface class ProfileRepository {
  Future<SafetyProfile?> loadPrimaryProfile();
  Future<void> savePrimaryProfile(SafetyProfile profile);
  Future<void> deletePrimaryProfile();
  Future<ConsentRecord?> loadConsent();
  Future<void> saveConsent(ConsentRecord consent);
}

abstract interface class ScanRepository {
  Future<ScanResult> analyzeBarcode({
    required String barcode,
    required SafetyProfile profile,
    required String locale,
  });

  Future<ScanResult> analyzeIngredients({
    required String text,
    required ScanSource source,
    required SafetyProfile profile,
    required bool userConfirmedCompleteLabel,
    required String locale,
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
