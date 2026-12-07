import 'package:freezed_annotation/freezed_annotation.dart';

part 'allergy_models.freezed.dart';
part 'allergy_models.g.dart';

enum RestrictionKind { euAllergen, customAvoid }

enum ProfileSubjectType { self, child, partner, other }

enum ScanSource { barcode, labelOcr, manual }

/// Where a result was evaluated: by the server or on a phone. The app and the
/// server use it; it is never shown to the user.
enum ScanOrigin { server, device }

enum ResultStatus { danger, caution, noConflictDetected, inconclusive }

enum EvidenceLocation { mainIngredient, traceStatement }

enum MatchStrength { canonical, synonym, exactText, ambiguous }

enum DataQualityReason {
  incompleteLabel,
  lowOcrQuality,
  missingProductData,
  offline,
  serviceUnavailable,
  unresolvedIngredient,
  userDidNotConfirmCompleteness,
}

@freezed
abstract class Restriction with _$Restriction {
  const factory Restriction({
    required String id,
    required String displayName,
    required RestrictionKind kind,
    @Default(<String>[]) List<String> aliases,
    @Default(false) bool exactMatchOnly,
  }) = _Restriction;

  factory Restriction.fromJson(Map<String, Object?> json) =>
      _$RestrictionFromJson(json);
}

@freezed
abstract class SafetyProfile with _$SafetyProfile {
  const factory SafetyProfile({
    @Default('primary') String id,
    required ProfileSubjectType subjectType,
    required String alias,
    @Default(<Restriction>[]) List<Restriction> restrictions,
    @Default(1) int version,
    DateTime? updatedAt,
  }) = _SafetyProfile;

  factory SafetyProfile.fromJson(Map<String, Object?> json) =>
      _$SafetyProfileFromJson(json);
}

@freezed
abstract class ConsentRecord with _$ConsentRecord {
  const factory ConsentRecord({
    required String version,
    required DateTime acceptedAt,
    required bool adultConfirmed,
    required bool healthDataConsent,
    @Default(false) bool guardianConfirmed,
  }) = _ConsentRecord;

  factory ConsentRecord.fromJson(Map<String, Object?> json) =>
      _$ConsentRecordFromJson(json);
}

@freezed
abstract class IngredientEvidence with _$IngredientEvidence {
  const factory IngredientEvidence({
    required String text,
    required EvidenceLocation location,
    String? canonicalId,
    String? sourceSpan,
  }) = _IngredientEvidence;

  factory IngredientEvidence.fromJson(Map<String, Object?> json) =>
      _$IngredientEvidenceFromJson(json);
}

class IngredientCorrection {
  const IngredientCorrection({required this.original, required this.suggested});

  final IngredientEvidence original;
  final IngredientEvidence suggested;

  factory IngredientCorrection.fromJson(Map<String, Object?> json) =>
      IngredientCorrection(
        original: IngredientEvidence.fromJson(
          json['original'] as Map<String, Object?>,
        ),
        suggested: IngredientEvidence.fromJson(
          json['suggested'] as Map<String, Object?>,
        ),
      );
}

@freezed
abstract class RestrictionMatch with _$RestrictionMatch {
  const factory RestrictionMatch({
    required Restriction restriction,
    required IngredientEvidence evidence,
    required MatchStrength strength,
  }) = _RestrictionMatch;

  factory RestrictionMatch.fromJson(Map<String, Object?> json) =>
      _$RestrictionMatchFromJson(json);
}

@freezed
abstract class DataQuality with _$DataQuality {
  const factory DataQuality({
    required bool isComplete,
    @Default(<DataQualityReason>[]) List<DataQualityReason> reasons,
    @Default(false) bool userConfirmedCompleteLabel,
  }) = _DataQuality;

  factory DataQuality.fromJson(Map<String, Object?> json) =>
      _$DataQualityFromJson(json);
}

@freezed
abstract class ProductInfo with _$ProductInfo {
  const factory ProductInfo({
    String? barcode,
    String? name,
    String? brand,
    String? source,
    DateTime? sourceUpdatedAt,
  }) = _ProductInfo;

  factory ProductInfo.fromJson(Map<String, Object?> json) =>
      _$ProductInfoFromJson(json);
}

/// A household member a scan was checked for, as they were at scan time.
@freezed
abstract class CheckedPerson with _$CheckedPerson {
  const factory CheckedPerson({
    required String id,
    required String alias,
    required ProfileSubjectType subjectType,
    @Default(<String>[]) List<String> restrictionIds,
  }) = _CheckedPerson;

  factory CheckedPerson.fromJson(Map<String, Object?> json) =>
      _$CheckedPersonFromJson(json);
}

@freezed
abstract class ScanResult with _$ScanResult {
  const factory ScanResult({
    required String id,
    required ScanSource source,
    required ResultStatus status,
    required ProductInfo product,
    required List<IngredientEvidence> evidence,
    required List<RestrictionMatch> matches,
    required DataQuality quality,
    required DateTime createdAt,
    required DateTime expiresAt,
    @Default('eu14-1') String ruleSetVersion,
    @Default('local-1') String taxonomyVersion,
    @Default('2026-08') String disclaimerVersion,
    @Default(<CheckedPerson>[]) List<CheckedPerson> checkedFor,
    @Default(ScanOrigin.server) ScanOrigin origin,
  }) = _ScanResult;

  factory ScanResult.fromJson(Map<String, Object?> json) =>
      _$ScanResultFromJson(json);
}

@freezed
abstract class OcrDocument with _$OcrDocument {
  const factory OcrDocument({
    required String fullText,
    @Default(<String>[]) List<String> lines,
    @Default(<String>[]) List<String> detectedLanguages,
    double? averageConfidence,
    required String engine,
  }) = _OcrDocument;

  factory OcrDocument.fromJson(Map<String, Object?> json) =>
      _$OcrDocumentFromJson(json);
}
