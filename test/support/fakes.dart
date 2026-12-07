import 'dart:io';

import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/repositories/repositories.dart';

class MemoryProfileRepository implements ProfileRepository {
  SafetyProfile? profile;
  ConsentRecord? consent;

  List<SafetyProfile> members = [];

  @override
  Future<List<SafetyProfile>> loadMembers() async => [...members];

  @override
  Future<void> saveMember(SafetyProfile value) async => members = [
    for (final item in members)
      if (item.id != value.id) item,
    value,
  ];

  @override
  Future<void> deleteMember(String id) async => members = [
    for (final item in members)
      if (item.id != id) item,
  ];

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
  Future<void> signOut() async {}
  @override
  Future<void> createEmailPassword(String email, String password) async {}
  @override
  Future<void> signInEmailPassword(String email, String password) async {}
  @override
  Future<void> signInGoogle() async {}
  @override
  Future<void> signInApple() async {}
  @override
  AccountDetails get account => const AccountDetails();
  @override
  Future<void> sendPasswordReset({String? email}) async {}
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

/// Background syncs can still be writing when a test ends.
Future<void> deleteWhenIdle(Directory directory) async {
  for (var attempt = 0; ; attempt++) {
    try {
      if (await directory.exists()) await directory.delete(recursive: true);
      return;
    } on FileSystemException {
      if (attempt == 20) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
  }
}
