from datetime import UTC, datetime

from fastapi import HTTPException

from app.catalog import EU_ALLERGENS
from app.evaluator import evaluate
from app.main import valid_barcode
from app.models import (
    DataQuality,
    EvidenceLocation,
    IngredientEvidence,
    ProfileSubjectType,
    ResultStatus,
    SafetyProfile,
    ScanSource,
)
from app.parser import parse_deterministically
from app.request_controls import SlidingWindowRateLimiter


def profile_with(allergen_id: str) -> SafetyProfile:
    restriction = next(item for item in EU_ALLERGENS if item.id == allergen_id)
    return SafetyProfile(
        subjectType=ProfileSubjectType.SELF,
        alias="Me",
        restrictions=[restriction],
    )


def test_incomplete_negative_evidence_never_returns_green() -> None:
    result = evaluate(
        profile=profile_with("en:milk"),
        source=ScanSource.MANUAL,
        evidence=[
            IngredientEvidence(
                text="water",
                location=EvidenceLocation.MAIN_INGREDIENT,
            )
        ],
        quality=DataQuality(isComplete=False),
        now=datetime(2026, 1, 1, tzinfo=UTC),
    )

    assert result.status is ResultStatus.INCONCLUSIVE
    assert result.expires_at == datetime(2027, 1, 1, tzinfo=UTC)


def test_positive_match_remains_danger_when_label_is_incomplete() -> None:
    result = evaluate(
        profile=profile_with("en:milk"),
        source=ScanSource.LABEL_OCR,
        evidence=[
            IngredientEvidence(
                text="casein",
                location=EvidenceLocation.MAIN_INGREDIENT,
            )
        ],
        quality=DataQuality(isComplete=False),
    )

    assert result.status is ResultStatus.DANGER
    assert result.matches[0].evidence.text == "casein"


def test_trace_match_is_caution() -> None:
    result = evaluate(
        profile=profile_with("en:peanuts"),
        source=ScanSource.MANUAL,
        evidence=[
            IngredientEvidence(
                text="orzeszki ziemne",
                location=EvidenceLocation.TRACE_STATEMENT,
            )
        ],
        quality=DataQuality(isComplete=True),
    )

    assert result.status is ResultStatus.CAUTION


def test_regulatory_wheat_maltodextrin_exception_does_not_match_gluten() -> None:
    result = evaluate(
        profile=profile_with("en:gluten"),
        source=ScanSource.MANUAL,
        evidence=[
            IngredientEvidence(
                text="wheat maltodextrin",
                location=EvidenceLocation.MAIN_INGREDIENT,
            )
        ],
        quality=DataQuality(isComplete=True),
    )

    assert result.status is ResultStatus.NO_CONFLICT_DETECTED
    assert result.matches == []


def test_parser_separates_polish_trace_statement() -> None:
    evidence = parse_deterministically(
        "Składniki: mąka ryżowa, cukier. Może zawierać mleko, orzechy."
    )

    assert [item.text for item in evidence] == [
        "mąka ryżowa",
        "cukier",
        "mleko",
        "orzechy",
    ]
    assert evidence[-1].location is EvidenceLocation.TRACE_STATEMENT


def test_ean_upc_check_digit_validation() -> None:
    assert valid_barcode("5901234123457")
    assert valid_barcode("96385074")
    assert not valid_barcode("5901234123456")
    assert not valid_barcode("not-a-barcode")


def test_rate_limiter_rejects_requests_above_the_window() -> None:
    limiter = SlidingWindowRateLimiter(requests_per_minute=2)
    limiter.check("user-1")
    limiter.check("user-1")

    try:
        limiter.check("user-1")
    except HTTPException as error:
        assert error.status_code == 429
        assert error.headers is not None
        assert "Retry-After" in error.headers
    else:
        raise AssertionError("Expected the third request to be rate limited")
