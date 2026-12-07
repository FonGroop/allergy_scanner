// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'allergy_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Restriction _$RestrictionFromJson(Map<String, dynamic> json) => _Restriction(
  id: json['id'] as String,
  displayName: json['displayName'] as String,
  kind: $enumDecode(_$RestrictionKindEnumMap, json['kind']),
  aliases:
      (json['aliases'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  exactMatchOnly: json['exactMatchOnly'] as bool? ?? false,
);

Map<String, dynamic> _$RestrictionToJson(_Restriction instance) =>
    <String, dynamic>{
      'id': instance.id,
      'displayName': instance.displayName,
      'kind': _$RestrictionKindEnumMap[instance.kind]!,
      'aliases': instance.aliases,
      'exactMatchOnly': instance.exactMatchOnly,
    };

const _$RestrictionKindEnumMap = {
  RestrictionKind.euAllergen: 'euAllergen',
  RestrictionKind.customAvoid: 'customAvoid',
};

_SafetyProfile _$SafetyProfileFromJson(Map<String, dynamic> json) =>
    _SafetyProfile(
      id: json['id'] as String? ?? 'primary',
      subjectType: $enumDecode(
        _$ProfileSubjectTypeEnumMap,
        json['subjectType'],
      ),
      alias: json['alias'] as String,
      restrictions:
          (json['restrictions'] as List<dynamic>?)
              ?.map((e) => Restriction.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <Restriction>[],
      version: (json['version'] as num?)?.toInt() ?? 1,
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$SafetyProfileToJson(_SafetyProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'subjectType': _$ProfileSubjectTypeEnumMap[instance.subjectType]!,
      'alias': instance.alias,
      'restrictions': instance.restrictions,
      'version': instance.version,
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };

const _$ProfileSubjectTypeEnumMap = {
  ProfileSubjectType.self: 'self',
  ProfileSubjectType.child: 'child',
  ProfileSubjectType.partner: 'partner',
  ProfileSubjectType.other: 'other',
};

_ConsentRecord _$ConsentRecordFromJson(Map<String, dynamic> json) =>
    _ConsentRecord(
      version: json['version'] as String,
      acceptedAt: DateTime.parse(json['acceptedAt'] as String),
      adultConfirmed: json['adultConfirmed'] as bool,
      healthDataConsent: json['healthDataConsent'] as bool,
      guardianConfirmed: json['guardianConfirmed'] as bool? ?? false,
    );

Map<String, dynamic> _$ConsentRecordToJson(_ConsentRecord instance) =>
    <String, dynamic>{
      'version': instance.version,
      'acceptedAt': instance.acceptedAt.toIso8601String(),
      'adultConfirmed': instance.adultConfirmed,
      'healthDataConsent': instance.healthDataConsent,
      'guardianConfirmed': instance.guardianConfirmed,
    };

_IngredientEvidence _$IngredientEvidenceFromJson(Map<String, dynamic> json) =>
    _IngredientEvidence(
      text: json['text'] as String,
      location: $enumDecode(_$EvidenceLocationEnumMap, json['location']),
      canonicalId: json['canonicalId'] as String?,
      sourceSpan: json['sourceSpan'] as String?,
    );

Map<String, dynamic> _$IngredientEvidenceToJson(_IngredientEvidence instance) =>
    <String, dynamic>{
      'text': instance.text,
      'location': _$EvidenceLocationEnumMap[instance.location]!,
      'canonicalId': instance.canonicalId,
      'sourceSpan': instance.sourceSpan,
    };

const _$EvidenceLocationEnumMap = {
  EvidenceLocation.mainIngredient: 'mainIngredient',
  EvidenceLocation.traceStatement: 'traceStatement',
};

_RestrictionMatch _$RestrictionMatchFromJson(Map<String, dynamic> json) =>
    _RestrictionMatch(
      restriction: Restriction.fromJson(
        json['restriction'] as Map<String, dynamic>,
      ),
      evidence: IngredientEvidence.fromJson(
        json['evidence'] as Map<String, dynamic>,
      ),
      strength: $enumDecode(_$MatchStrengthEnumMap, json['strength']),
    );

Map<String, dynamic> _$RestrictionMatchToJson(_RestrictionMatch instance) =>
    <String, dynamic>{
      'restriction': instance.restriction,
      'evidence': instance.evidence,
      'strength': _$MatchStrengthEnumMap[instance.strength]!,
    };

const _$MatchStrengthEnumMap = {
  MatchStrength.canonical: 'canonical',
  MatchStrength.synonym: 'synonym',
  MatchStrength.exactText: 'exactText',
  MatchStrength.ambiguous: 'ambiguous',
};

_DataQuality _$DataQualityFromJson(Map<String, dynamic> json) => _DataQuality(
  isComplete: json['isComplete'] as bool,
  reasons:
      (json['reasons'] as List<dynamic>?)
          ?.map((e) => $enumDecode(_$DataQualityReasonEnumMap, e))
          .toList() ??
      const <DataQualityReason>[],
  userConfirmedCompleteLabel:
      json['userConfirmedCompleteLabel'] as bool? ?? false,
);

Map<String, dynamic> _$DataQualityToJson(_DataQuality instance) =>
    <String, dynamic>{
      'isComplete': instance.isComplete,
      'reasons': instance.reasons
          .map((e) => _$DataQualityReasonEnumMap[e]!)
          .toList(),
      'userConfirmedCompleteLabel': instance.userConfirmedCompleteLabel,
    };

const _$DataQualityReasonEnumMap = {
  DataQualityReason.incompleteLabel: 'incompleteLabel',
  DataQualityReason.lowOcrQuality: 'lowOcrQuality',
  DataQualityReason.missingProductData: 'missingProductData',
  DataQualityReason.offline: 'offline',
  DataQualityReason.serviceUnavailable: 'serviceUnavailable',
  DataQualityReason.unresolvedIngredient: 'unresolvedIngredient',
  DataQualityReason.userDidNotConfirmCompleteness:
      'userDidNotConfirmCompleteness',
};

_ProductInfo _$ProductInfoFromJson(Map<String, dynamic> json) => _ProductInfo(
  barcode: json['barcode'] as String?,
  name: json['name'] as String?,
  brand: json['brand'] as String?,
  source: json['source'] as String?,
  sourceUpdatedAt: json['sourceUpdatedAt'] == null
      ? null
      : DateTime.parse(json['sourceUpdatedAt'] as String),
);

Map<String, dynamic> _$ProductInfoToJson(_ProductInfo instance) =>
    <String, dynamic>{
      'barcode': instance.barcode,
      'name': instance.name,
      'brand': instance.brand,
      'source': instance.source,
      'sourceUpdatedAt': instance.sourceUpdatedAt?.toIso8601String(),
    };

_CheckedPerson _$CheckedPersonFromJson(Map<String, dynamic> json) =>
    _CheckedPerson(
      id: json['id'] as String,
      alias: json['alias'] as String,
      subjectType: $enumDecode(
        _$ProfileSubjectTypeEnumMap,
        json['subjectType'],
      ),
      restrictionIds:
          (json['restrictionIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
    );

Map<String, dynamic> _$CheckedPersonToJson(_CheckedPerson instance) =>
    <String, dynamic>{
      'id': instance.id,
      'alias': instance.alias,
      'subjectType': _$ProfileSubjectTypeEnumMap[instance.subjectType]!,
      'restrictionIds': instance.restrictionIds,
    };

_ScanResult _$ScanResultFromJson(Map<String, dynamic> json) => _ScanResult(
  id: json['id'] as String,
  source: $enumDecode(_$ScanSourceEnumMap, json['source']),
  status: $enumDecode(_$ResultStatusEnumMap, json['status']),
  product: ProductInfo.fromJson(json['product'] as Map<String, dynamic>),
  evidence: (json['evidence'] as List<dynamic>)
      .map((e) => IngredientEvidence.fromJson(e as Map<String, dynamic>))
      .toList(),
  matches: (json['matches'] as List<dynamic>)
      .map((e) => RestrictionMatch.fromJson(e as Map<String, dynamic>))
      .toList(),
  quality: DataQuality.fromJson(json['quality'] as Map<String, dynamic>),
  createdAt: DateTime.parse(json['createdAt'] as String),
  expiresAt: DateTime.parse(json['expiresAt'] as String),
  ruleSetVersion: json['ruleSetVersion'] as String? ?? 'eu14-1',
  taxonomyVersion: json['taxonomyVersion'] as String? ?? 'local-1',
  disclaimerVersion: json['disclaimerVersion'] as String? ?? '2026-08',
  checkedFor:
      (json['checkedFor'] as List<dynamic>?)
          ?.map((e) => CheckedPerson.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <CheckedPerson>[],
  origin:
      $enumDecodeNullable(_$ScanOriginEnumMap, json['origin']) ??
      ScanOrigin.server,
);

Map<String, dynamic> _$ScanResultToJson(_ScanResult instance) =>
    <String, dynamic>{
      'id': instance.id,
      'source': _$ScanSourceEnumMap[instance.source]!,
      'status': _$ResultStatusEnumMap[instance.status]!,
      'product': instance.product,
      'evidence': instance.evidence,
      'matches': instance.matches,
      'quality': instance.quality,
      'createdAt': instance.createdAt.toIso8601String(),
      'expiresAt': instance.expiresAt.toIso8601String(),
      'ruleSetVersion': instance.ruleSetVersion,
      'taxonomyVersion': instance.taxonomyVersion,
      'disclaimerVersion': instance.disclaimerVersion,
      'checkedFor': instance.checkedFor,
      'origin': _$ScanOriginEnumMap[instance.origin]!,
    };

const _$ScanSourceEnumMap = {
  ScanSource.barcode: 'barcode',
  ScanSource.labelOcr: 'labelOcr',
  ScanSource.manual: 'manual',
};

const _$ResultStatusEnumMap = {
  ResultStatus.danger: 'danger',
  ResultStatus.caution: 'caution',
  ResultStatus.noConflictDetected: 'noConflictDetected',
  ResultStatus.inconclusive: 'inconclusive',
};

const _$ScanOriginEnumMap = {
  ScanOrigin.server: 'server',
  ScanOrigin.device: 'device',
};

_OcrDocument _$OcrDocumentFromJson(Map<String, dynamic> json) => _OcrDocument(
  fullText: json['fullText'] as String,
  lines:
      (json['lines'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  detectedLanguages:
      (json['detectedLanguages'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  averageConfidence: (json['averageConfidence'] as num?)?.toDouble(),
  engine: json['engine'] as String,
);

Map<String, dynamic> _$OcrDocumentToJson(_OcrDocument instance) =>
    <String, dynamic>{
      'fullText': instance.fullText,
      'lines': instance.lines,
      'detectedLanguages': instance.detectedLanguages,
      'averageConfidence': instance.averageConfidence,
      'engine': instance.engine,
    };
