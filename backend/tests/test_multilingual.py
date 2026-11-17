import json
from pathlib import Path

import httpx
import pytest

from app.catalog import CATALOG_BY_ID
from app.evaluator import evaluate
from app.models import (
    DataQuality,
    EvidenceLocation,
    IngredientEvidence,
    Restriction,
    RestrictionKind,
    SafetyProfile,
    ScanSource,
)
from app.off_client import OpenFoodFactsClient
from app.parser import parse_deterministically
from app.settings import Settings

CASES = json.loads(
    (Path(__file__).parents[2] / "test/fixtures/multilingual_scans.json").read_text()
)


def old_restriction(key: str) -> Restriction:
    # Saved profiles must work without resaving or updating their old alias lists.
    return Restriction(
        id=key,
        display_name=(
            CATALOG_BY_ID[key].display_name
            if key in CATALOG_BY_ID
            else key.removeprefix("custom:").replace("-", " ")
        ),
        kind=RestrictionKind.CUSTOM_AVOID
        if key.startswith("custom:")
        else RestrictionKind.EU_ALLERGEN,
        aliases=[],
        exact_match_only=key.startswith("custom:"),
    )


@pytest.mark.parametrize("case", CASES, ids=[case["name"] for case in CASES])
def test_shared_multilingual_cases(case: dict) -> None:
    result = evaluate(
        profile=SafetyProfile(
            subject_type="self",
            alias="Me",
            restrictions=[old_restriction(key) for key in case["restrictions"]],
        ),
        source=ScanSource.LABEL_OCR,
        evidence=parse_deterministically(case["text"]),
        quality=DataQuality(is_complete=True),
    )
    assert result.status.value == case["status"]
    if "strength" in case:
        assert all(m.strength.value == case["strength"] for m in result.matches)
    for location in EvidenceLocation:
        assert {m.restriction.id for m in result.matches if m.evidence.location == location} == set(
            case["expected"].get(location.value, [])
        )


def test_duplicates_do_not_hide_direct_or_trace_evidence() -> None:
    evidence = parse_deterministically("Milk, MILK. May contain milk, milk.")
    milk = old_restriction("en:milk")
    result = evaluate(
        profile=SafetyProfile(subject_type="self", alias="Me", restrictions=[milk, milk]),
        source=ScanSource.MANUAL,
        evidence=evidence,
        quality=DataQuality(is_complete=True),
    )
    assert len(result.matches) == 2
    assert {match.evidence.location for match in result.matches} == set(EvidenceLocation)
    assert result.status.value == "danger"


@pytest.mark.asyncio
async def test_barcode_reads_both_languages_and_tags() -> None:
    def respond(request: httpx.Request) -> httpx.Response:
        assert "ingredients_text_pl" in request.url.params["fields"]
        assert "ingredients_text_en" in request.url.params["fields"]
        return httpx.Response(
            200,
            json={
                "status": 1,
                "product": {
                    "ingredients_text_pl": (
                        "Składniki: mąka PSZENNA, lecytyny SOJOWE, cukier. Może zawierać mleko."
                    ),
                    "ingredients_text_en": (
                        "Ingredients: wheat flour, soy lecithin, sugar. May contain milk."
                    ),
                    "ingredients_tags": ["en:sugar", "en:sugar"],
                    "allergens_tags": ["en:gluten", "en:soybeans"],
                    "traces_tags": ["en:milk", "en:milk"],
                },
            },
        )

    async with httpx.AsyncClient(transport=httpx.MockTransport(respond)) as client:
        product = await OpenFoodFactsClient(Settings(), client).lookup("5901234123457")
    assert product is not None
    assert product.complete
    result = evaluate(
        profile=SafetyProfile(
            subject_type="self",
            alias="Me",
            restrictions=[
                old_restriction(key)
                for key in ["en:gluten", "en:soybeans", "en:milk", "custom:cukier"]
            ],
        ),
        source=ScanSource.BARCODE,
        evidence=product.evidence,
        quality=DataQuality(is_complete=product.complete),
    )
    assert {m.restriction.id for m in result.matches} == {
        "en:gluten",
        "en:soybeans",
        "en:milk",
        "custom:cukier",
    }
    assert all(
        m.evidence.location == EvidenceLocation.TRACE_STATEMENT
        for m in result.matches
        if m.restriction.id == "en:milk"
    )


def test_canonical_custom_ingredient_matches_old_polish_profile() -> None:
    result = evaluate(
        profile=SafetyProfile(
            subject_type="self", alias="Me", restrictions=[old_restriction("custom:cukier")]
        ),
        source=ScanSource.BARCODE,
        evidence=[
            IngredientEvidence(
                text="sugar", canonical_id="en:sugar", location=EvidenceLocation.MAIN_INGREDIENT
            )
        ],
        quality=DataQuality(is_complete=True),
    )
    assert result.status.value == "danger"


@pytest.mark.asyncio
async def test_barcode_ignores_unsupported_default_language_claims() -> None:
    async with httpx.AsyncClient(
        transport=httpx.MockTransport(
            lambda _: httpx.Response(
                200,
                json={
                    "status": 1,
                    "product": {
                        "lang": "fr",
                        "ingredients_text": "Sucre, vanilline. Sans gluten.",
                        "ingredients_text_en": "Sugar, vanillin. Gluten-free.",
                        "ingredients_tags": ["en:sugar"],
                        "allergens_tags": [],
                        "traces_tags": [],
                    },
                },
            )
        )
    ) as client:
        product = await OpenFoodFactsClient(Settings(), client).lookup("3017620422003")
    assert product is not None
    assert not any("Sans gluten" in item.text for item in product.evidence)
    result = evaluate(
        profile=SafetyProfile(
            subject_type="self", alias="Me", restrictions=[old_restriction("en:gluten")]
        ),
        source=ScanSource.BARCODE,
        evidence=product.evidence,
        quality=DataQuality(is_complete=product.complete),
    )
    assert result.matches == []


@pytest.mark.asyncio
@pytest.mark.parametrize("language,text", [("pl", "mąka pszenna"), ("en", "wheat flour")])
async def test_barcode_uses_supported_default_language(language: str, text: str) -> None:
    async with httpx.AsyncClient(
        transport=httpx.MockTransport(
            lambda _: httpx.Response(
                200,
                json={
                    "status": 1,
                    "product": {
                        "lang": language,
                        "ingredients_text": text,
                        "allergens_tags": [],
                        "traces_tags": [],
                    },
                },
            )
        )
    ) as client:
        product = await OpenFoodFactsClient(Settings(), client).lookup("5901234123457")
    assert product is not None
    assert product.complete
    assert product.evidence[0].text == text
