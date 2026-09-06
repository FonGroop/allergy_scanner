import re
import unicodedata
from datetime import UTC, datetime, timedelta
from uuid import uuid4

from .models import (
    DataQuality,
    EvidenceLocation,
    IngredientEvidence,
    MatchStrength,
    ProductInfo,
    Restriction,
    RestrictionMatch,
    ResultStatus,
    SafetyProfile,
    ScanResult,
    ScanSource,
)

GLUTEN_EXEMPTIONS = {
    "wheat maltodextrin",
    "maltodekstryna pszenna",
    "wheat glucose syrup",
    "syrop glukozowy z pszenicy",
    "barley glucose syrup",
    "syrop glukozowy z jęczmienia",
}


def normalize(value: str) -> str:
    normalized = unicodedata.normalize("NFKC", value).lower()
    return re.sub(r"\s+", " ", re.sub(r"[^a-z0-9ąćęłńóśźż]+", " ", normalized)).strip()


def contains_phrase(haystack: str, needle: str) -> bool:
    return bool(needle and re.search(rf"(?:^|\s){re.escape(needle)}(?:\s|$)", haystack))


def match_restriction(
    restriction: Restriction,
    evidence: IngredientEvidence,
) -> MatchStrength | None:
    if evidence.canonical_id == restriction.id:
        return MatchStrength.CANONICAL

    text = normalize(evidence.text)
    if contains_phrase(text, normalize(restriction.display_name)):
        return MatchStrength.EXACT_TEXT

    for alias in restriction.aliases:
        if restriction.id == "en:gluten" and any(item in text for item in GLUTEN_EXEMPTIONS):
            continue
        if contains_phrase(text, normalize(alias)):
            return (
                MatchStrength.EXACT_TEXT if restriction.exact_match_only else MatchStrength.SYNONYM
            )
    return None


def evaluate(
    *,
    profile: SafetyProfile,
    source: ScanSource,
    evidence: list[IngredientEvidence],
    quality: DataQuality,
    product: ProductInfo | None = None,
    now: datetime | None = None,
) -> ScanResult:
    matches = [
        RestrictionMatch(restriction=restriction, evidence=item, strength=strength)
        for item in evidence
        for restriction in profile.restrictions
        if (strength := match_restriction(restriction, item)) is not None
    ]
    direct = any(
        match.evidence.location is EvidenceLocation.MAIN_INGREDIENT
        and match.strength is not MatchStrength.AMBIGUOUS
        for match in matches
    )
    caution = any(
        match.evidence.location is EvidenceLocation.TRACE_STATEMENT
        or match.strength is MatchStrength.AMBIGUOUS
        for match in matches
    )
    status = (
        ResultStatus.DANGER
        if direct
        else ResultStatus.CAUTION
        if caution
        else ResultStatus.NO_CONFLICT_DETECTED
        if quality.is_complete
        else ResultStatus.INCONCLUSIVE
    )
    timestamp = now or datetime.now(UTC)
    return ScanResult(
        id=str(uuid4()),
        source=source,
        status=status,
        product=product or ProductInfo(source="Local rules"),
        evidence=evidence,
        matches=matches,
        quality=quality,
        created_at=timestamp,
        expires_at=timestamp + timedelta(days=365),
    )
