import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/repositories/repositories.dart';

class MemoryProfileRepository implements ProfileRepository {
  SafetyProfile? profile;
  ConsentRecord? consent;

  @override
  Future<void> deletePrimaryProfile() async => profile = null;

  @override
  Future<SafetyProfile?> loadPrimaryProfile() async => profile;

  @override
  Future<ConsentRecord?> loadConsent() async => consent;

  @override
  Future<void> saveConsent(ConsentRecord value) async => consent = value;

  @override
  Future<void> savePrimaryProfile(SafetyProfile value) async => profile = value;
}

class FakeAuthRepository implements AuthRepository {
  @override
  String? get email => null;
  @override
  bool get isAnonymous => true;
  @override
  Future<String?> appCheckToken() async => null;
  @override
  Future<void> deleteAccount() async {}
  @override
  Future<String> ensureAnonymousSession() async => 'test-user';
  @override
  Future<String?> idToken() async => null;
  @override
  Future<void> linkApple() async {}
  @override
  Future<void> linkEmailPassword(String email, String password) async {}
  @override
  Future<void> linkGoogle() async {}
}

class FakeOcrService implements OcrService {
  @override
  Future<OcrDocument> recognize(String imagePath) async => const OcrDocument(
    fullText: 'Ingredients: oats, milk. May contain peanuts.',
    lines: ['Ingredients: oats, milk.', 'May contain peanuts.'],
    detectedLanguages: ['en'],
    averageConfidence: 0.98,
    engine: 'Test OCR',
  );
}
