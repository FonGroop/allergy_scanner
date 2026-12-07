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
    PARTNER = "partner"
    OTHER = "other"


PRIMARY_PROFILE_ID = "primary"
# The account owner plus up to seven household members.
MAX_HOUSEHOLD_PROFILES = 8
PROFILE_ID_PATTERN = r"^[A-Za-z0-9_-]{1,64}$"


class ScanSource(StrEnum):
    BARCODE = "barcode"
    LABEL_OCR = "labelOcr"
    MANUAL = "manual"


class ScanOrigin(StrEnum):
    """Where a result was evaluated. Kept for the app and the server, never shown."""

    SERVER = "server"
    DEVICE = "device"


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
    id: str = Field(default=PRIMARY_PROFILE_ID, pattern=PROFILE_ID_PATTERN)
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


class CheckedPerson(ApiModel):
    """Who a scan was checked for, as they were at scan time."""

    id: str
    alias: str
    subject_type: ProfileSubjectType
    restriction_ids: list[str] = Field(default_factory=list)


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
    checked_for: list[CheckedPerson] = Field(default_factory=list)
    origin: ScanOrigin = ScanOrigin.SERVER


# A phone uploads its own results in batches; the client keeps each request small.
MAX_DEVICE_UPLOAD = 25
DEVICE_UPLOAD_BYTES = 512_000


class DeviceScanUpload(ApiModel):
    results: list[ScanResult] = Field(min_length=1, max_length=MAX_DEVICE_UPLOAD)


class BarcodeScanRequest(ApiModel):
    barcode: str = Field(min_length=8, max_length=13, pattern=r"^\d+$")
    profile_id: str = "primary"
    profile: SafetyProfile | None = None
    # When set, the scan is checked against each of these saved household profiles.
    profile_ids: list[str] | None = Field(
        default=None, min_length=1, max_length=MAX_HOUSEHOLD_PROFILES
    )


class IngredientScanRequest(ApiModel):
    text: str = Field(min_length=2, max_length=50_000)
    source: ScanSource
    profile_id: str = "primary"
    profile: SafetyProfile | None = None
    # When set, the scan is checked against each of these saved household profiles.
    profile_ids: list[str] | None = Field(
        default=None, min_length=1, max_length=MAX_HOUSEHOLD_PROFILES
    )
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
