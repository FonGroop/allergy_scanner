import re
from collections.abc import Sequence
from datetime import UTC, datetime, timedelta
from uuid import uuid4

from .catalog import CATALOG_BY_ID, current_restriction, normalize
from .models import (
    DataQuality,
    EvidenceLocation,
    IngredientCorrection,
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
from .typo_matcher import has_typo_match

GLUTEN_EXEMPTIONS = {
    "wheat maltodextrin",
    "maltodekstryna pszenna",
    "wheat glucose syrup",
    "syrop glukozowy z pszenicy",
    "barley glucose syrup",
    "syrop glukozowy z jęczmienia",
    "gluten faee",  # OCR read of the gluten-free claim.
}
PLANT_DAIRY_PHRASES = (
    "cocoa butter",
    "cacao butter",
    "coconut milk",
    "coconut cream",
    "peanut butter",
    "masło kakaowe",
    "masła kakaowego",
    "mleko kokosowe",
    "mleka kokosowego",
    "masło orzechowe",
)


def contains_phrase(haystack: str, needle: str) -> bool:
    return bool(needle and re.search(rf"(?:^|\s){re.escape(needle)}(?:\s|$)", haystack))


def match_restriction(
    restriction: Restriction,
    evidence: IngredientEvidence,
) -> MatchStrength | None:
    if evidence.canonical_id == restriction.id:
        return MatchStrength.CANONICAL

    current = current_restriction(restriction)
    if current is not None and evidence.canonical_id == current.id:
        return MatchStrength.CANONICAL
    restriction_id = current.id if current else restriction.id
    text = normalize(evidence.text)
    is_trace = evidence.location == EvidenceLocation.TRACE_STATEMENT
    aliases = [*restriction.aliases, *(current.aliases if current else [])]
    if is_trace and restriction_id == "en:milk":
        aliases.append("dairy")
    # Explicit absence claims are not ingredient evidence. Remove only the claim,
    # leaving any separate positive mention available for matching.
    terms = [restriction.display_name, *aliases]
    for alias in sorted(set(terms), key=len, reverse=True):
        escaped = re.escape(normalize(alias))
        text = re.sub(
            rf"(?:^|\s)(?:{escaped} free|"
            rf"(?:free from|without|no|bez|nie zawiera) {escaped})(?=\s|$)",
            " ",
            text,
        )
    if restriction_id == "en:gluten":
        # Remove only the exempt ingredient, never another wheat/barley ingredient nearby.
        for phrase in GLUTEN_EXEMPTIONS:
            text = re.sub(rf"(?:^|\s){re.escape(normalize(phrase))}(?=\s|$)", " ", text)
    if restriction_id == "en:milk":
        for phrase in PLANT_DAIRY_PHRASES:
            text = re.sub(rf"(?:^|\s){re.escape(normalize(phrase))}(?=\s|$)", " ", text)
        text = re.sub(r"(?:^|\s)non dairy(?=\s|$)", " ", text)
    if restriction_id == "en:nuts":
        # Peanut names contain the Polish generic word for nuts, but are a separate allergen.
        for phrase in sorted(CATALOG_BY_ID["en:peanuts"].aliases, key=len, reverse=True):
            text = re.sub(rf"(?:^|\s){re.escape(normalize(phrase))}(?=\s|$)", " ", text)
    text = normalize(text)
    if contains_phrase(text, normalize(restriction.display_name)):
        return MatchStrength.EXACT_TEXT
    for alias in aliases:
        if contains_phrase(text, normalize(alias)):
            return (
                MatchStrength.EXACT_TEXT if restriction.exact_match_only else MatchStrength.SYNONYM
            )
    # Only curated ingredients use typo tolerance. Canonical database tags and
    # unknown exact-only custom restrictions must not be guessed.
    if (
        current is not None
        and evidence.canonical_id is None
        and has_typo_match(text, current.aliases, trace=is_trace)
    ):
        return MatchStrength.AMBIGUOUS
    return None


def evaluate(
    *,
    profile: SafetyProfile,
    source: ScanSource,
    evidence: list[IngredientEvidence],
    quality: DataQuality,
    corrections: Sequence[IngredientCorrection] = (),
    product: ProductInfo | None = None,
    now: datetime | None = None,
) -> ScanResult:
    # Collapse repeated evidence while preserving separate main and trace findings.
    evidence = list(
        {
            (item.location, item.canonical_id, normalize(item.text)): item for item in evidence
        }.values()
    )
    matches = [
        RestrictionMatch(restriction=restriction, evidence=item, strength=strength)
        for item in evidence
        for restriction in profile.restrictions
        if (strength := match_restriction(restriction, item)) is not None
    ]
    matches = list(
        {
            (
                (current_restriction(m.restriction) or m.restriction).id,
                m.evidence.location,
                m.evidence.canonical_id,
                normalize(m.evidence.text),
            ): m
            for m in matches
        }.values()
    )
    found = {(match.restriction.id, match.evidence.location) for match in matches}
    for correction in corrections:
        for restriction in profile.restrictions:
            key = (restriction.id, correction.original.location)
            if key in found or current_restriction(restriction) is None:
                continue
            if match_restriction(restriction, correction.suggested) in (
                MatchStrength.EXACT_TEXT,
                MatchStrength.SYNONYM,
            ):
                matches.append(
                    RestrictionMatch(
                        restriction=restriction,
                        evidence=correction.suggested,
                        strength=MatchStrength.AMBIGUOUS,
                    )
                )
                found.add(key)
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
        rule_set_version="eu14-pl-en-label-9",
        source=source,
        status=status,
        product=product or ProductInfo(source="Local rules"),
        evidence=evidence,
        matches=matches,
        quality=quality,
        created_at=timestamp,
        expires_at=timestamp + timedelta(days=365),
    )
