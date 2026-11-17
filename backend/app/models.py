from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime
from enum import StrEnum

from pydantic import BaseModel, ConfigDict, Field


def to_camel(value: str) -> str:
    head, *tail = value.split("_")
    return head + "".join(part.capitalize() for part in tail)


class ApiModel(BaseModel):
    model_config = ConfigDict(alias_generator=to_camel, populate_by_name=True)


class RestrictionKind(StrEnum):
    EU_ALLERGEN = "euAllergen"
    CUSTOM_AVOID = "customAvoid"


class ProfileSubjectType(StrEnum):
    SELF = "self"
    CHILD = "child"


class ScanSource(StrEnum):
    BARCODE = "barcode"
    LABEL_OCR = "labelOcr"
    MANUAL = "manual"


class ResultStatus(StrEnum):
    DANGER = "danger"
    CAUTION = "caution"
    NO_CONFLICT_DETECTED = "noConflictDetected"
    INCONCLUSIVE = "inconclusive"


class EvidenceLocation(StrEnum):
    MAIN_INGREDIENT = "mainIngredient"
    TRACE_STATEMENT = "traceStatement"


class MatchStrength(StrEnum):
    CANONICAL = "canonical"
    SYNONYM = "synonym"
    EXACT_TEXT = "exactText"
    AMBIGUOUS = "ambiguous"


class DataQualityReason(StrEnum):
    INCOMPLETE_LABEL = "incompleteLabel"
    LOW_OCR_QUALITY = "lowOcrQuality"
    MISSING_PRODUCT_DATA = "missingProductData"
    OFFLINE = "offline"
    SERVICE_UNAVAILABLE = "serviceUnavailable"
    UNRESOLVED_INGREDIENT = "unresolvedIngredient"
    USER_DID_NOT_CONFIRM = "userDidNotConfirmCompleteness"


class Restriction(ApiModel):
    id: str
    display_name: str
    kind: RestrictionKind
    aliases: list[str] = Field(default_factory=list)
    exact_match_only: bool = False


class SafetyProfile(ApiModel):
    id: str = "primary"
    subject_type: ProfileSubjectType
    alias: str = Field(max_length=32)
    restrictions: list[Restriction] = Field(default_factory=list, max_length=40)
    version: int = 1
    updated_at: datetime | None = None


class ConsentRecord(ApiModel):
    version: str = Field(min_length=1, max_length=64)
    accepted_at: datetime
    adult_confirmed: bool
    health_data_consent: bool
    guardian_confirmed: bool = False


class IngredientEvidence(ApiModel):
    text: str
    location: EvidenceLocation
    canonical_id: str | None = None
    source_span: str | None = None


@dataclass(frozen=True)
class IngredientCorrection:
    original: IngredientEvidence
    suggested: IngredientEvidence


class LabelCorrectionRequest(ApiModel):
    text: str = Field(min_length=2, max_length=50_000)


class LabelCorrectionAvailability(ApiModel):
    available: bool


class LabelCorrectionSuggestion(ApiModel):
    original: IngredientEvidence
    suggested: IngredientEvidence


class RestrictionMatch(ApiModel):
    restriction: Restriction
    evidence: IngredientEvidence
    strength: MatchStrength


class DataQuality(ApiModel):
    is_complete: bool
    reasons: list[DataQualityReason] = Field(default_factory=list)
    user_confirmed_complete_label: bool = False


class ProductInfo(ApiModel):
    barcode: str | None = None
    name: str | None = None
    brand: str | None = None
    source: str | None = None
    source_updated_at: datetime | None = None


class ScanResult(ApiModel):
    id: str
    source: ScanSource
    status: ResultStatus
    product: ProductInfo
    evidence: list[IngredientEvidence]
    matches: list[RestrictionMatch]
    quality: DataQuality
    created_at: datetime
    expires_at: datetime
    rule_set_version: str = "eu14-1"
    taxonomy_version: str = "off-daily"
    disclaimer_version: str = "2026-08"


class BarcodeScanRequest(ApiModel):
    barcode: str = Field(min_length=8, max_length=13, pattern=r"^\d+$")
    profile_id: str = "primary"
    profile: SafetyProfile | None = None


class IngredientScanRequest(ApiModel):
    text: str = Field(min_length=2, max_length=50_000)
    source: ScanSource
    profile_id: str = "primary"
    profile: SafetyProfile | None = None
    user_confirmed_complete_label: bool = False


class RestrictionResolveRequest(ApiModel):
    query: str = Field(min_length=2, max_length=120)
    locale: str = "pl"


class RestrictionCandidate(ApiModel):
    restriction: Restriction
    canonical: bool


class FeedbackRequest(ApiModel):
    category: str = Field(min_length=2, max_length=64)
    comment: str = Field(default="", max_length=1_000)
