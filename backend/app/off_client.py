from __future__ import annotations

from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

import httpx

from .models import EvidenceLocation, IngredientEvidence, ProductInfo
from .settings import Settings


@dataclass(frozen=True)
class ProductEvidence:
    product: ProductInfo
    evidence: list[IngredientEvidence]
    complete: bool


class OpenFoodFactsClient:
    fields = (
        "code,product_name,brands,ingredients_text,ingredients_tags,allergens_tags,"
        "traces_tags,ingredients_analysis_tags,last_modified_t"
    )

    def __init__(self, settings: Settings, client: httpx.AsyncClient | None = None) -> None:
        self._settings = settings
        self._client = client or httpx.AsyncClient(timeout=8)
        self._cache: dict[str, tuple[datetime, ProductEvidence]] = {}

    async def lookup(self, barcode: str) -> ProductEvidence | None:
        cached = self._cache.get(barcode)
        if cached and cached[0] > datetime.now(UTC):
            return cached[1]
        response = await self._client.get(
            f"{self._settings.open_food_facts_base_url}/api/v2/product/{barcode}.json",
            params={"fields": self.fields},
            headers={"User-Agent": self._settings.open_food_facts_user_agent},
        )
        response.raise_for_status()
        body = response.json()
        if body.get("status") != 1 or not isinstance(body.get("product"), dict):
            return None
        product = body["product"]
        ingredient_tags = _tags(product.get("ingredients_tags"))
        allergen_tags = _tags(product.get("allergens_tags"))
        trace_tags = _tags(product.get("traces_tags"))
        evidence = [
            *[
                IngredientEvidence(
                    text=_display(tag),
                    canonical_id=tag,
                    location=EvidenceLocation.MAIN_INGREDIENT,
                )
                for tag in dict.fromkeys([*ingredient_tags, *allergen_tags])
            ],
            *[
                IngredientEvidence(
                    text=_display(tag),
                    canonical_id=tag,
                    location=EvidenceLocation.TRACE_STATEMENT,
                )
                for tag in trace_tags
            ],
        ]
        timestamp = _timestamp(product.get("last_modified_t"))
        result = ProductEvidence(
            product=ProductInfo(
                barcode=barcode,
                name=_optional_text(product.get("product_name")),
                brand=_optional_text(product.get("brands")),
                source="Open Food Facts",
                source_updated_at=timestamp,
            ),
            evidence=evidence,
            complete=(
                bool(ingredient_tags or product.get("ingredients_text"))
                and "allergens_tags" in product
                and "traces_tags" in product
            ),
        )
        self._cache[barcode] = (
            datetime.now(UTC) + timedelta(seconds=self._settings.product_cache_seconds),
            result,
        )
        return result


def _tags(value: object) -> list[str]:
    return [str(item).strip() for item in value] if isinstance(value, list) else []


def _display(tag: str) -> str:
    return tag.split(":", 1)[-1].replace("-", " ").replace("_", " ")


def _optional_text(value: object) -> str | None:
    text = str(value).strip() if value is not None else ""
    return text or None


def _timestamp(value: object) -> datetime | None:
    try:
        return datetime.fromtimestamp(int(str(value)), UTC)
    except (TypeError, ValueError, OSError):
        return None
