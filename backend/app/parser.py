import json
import re

import httpx

from .models import EvidenceLocation, IngredientEvidence
from .settings import Settings

TRACE_MARKER = re.compile(
    r"\b(może zawierać|moze zawierac|śladowe ilości|sladowe ilosci|may contain|"
    r"traces of|produced in a facility)\b",
    re.IGNORECASE,
)
INGREDIENT_MARKER = re.compile(
    r"^\s*(ingredients|ingredient list|składniki|skład)\s*[:\-]?\s*",
    re.IGNORECASE,
)


def parse_deterministically(raw_text: str) -> list[IngredientEvidence]:
    text = raw_text.replace("\r\n", "\n").strip()
    if not text:
        return []
    match = TRACE_MARKER.search(text)
    main_text = text if match is None else text[: match.start()]
    trace_text = "" if match is None else text[match.end() :]
    return [
        *_split(main_text, EvidenceLocation.MAIN_INGREDIENT),
        *_split(trace_text, EvidenceLocation.TRACE_STATEMENT),
    ]


def _split(text: str, location: EvidenceLocation) -> list[IngredientEvidence]:
    cleaned = INGREDIENT_MARKER.sub("", text, count=1)
    return [
        IngredientEvidence(text=value, location=location, source_span=value)
        for item in re.split(r"[,;\n]+", cleaned)
        if len(value := item.strip(" .:-")) >= 2
    ]


class OpenAIIngredientParser:
    def __init__(self, settings: Settings, client: httpx.AsyncClient | None = None) -> None:
        self._settings = settings
        self._client = client or httpx.AsyncClient(timeout=12)

    async def parse_when_needed(
        self,
        raw_text: str,
        deterministic: list[IngredientEvidence],
    ) -> list[IngredientEvidence]:
        if (
            not self._settings.enable_llm_fallback
            or not self._settings.openai_api_key
            or len(deterministic) >= 2
        ):
            return deterministic
        response = await self._client.post(
            "https://api.openai.com/v1/responses",
            headers={
                "Authorization": f"Bearer {self._settings.openai_api_key}",
                "Content-Type": "application/json",
            },
            json={
                "model": self._settings.openai_model,
                "store": False,
                "temperature": 0,
                "input": [
                    {
                        "role": "system",
                        "content": (
                            "Extract only ingredients supported by the supplied label. "
                            "Separate primary ingredients from cross-contamination warnings. "
                            "Never decide whether the product is safe."
                        ),
                    },
                    {"role": "user", "content": raw_text},
                ],
                "text": {
                    "format": {
                        "type": "json_schema",
                        "name": "ingredient_evidence",
                        "strict": True,
                        "schema": {
                            "type": "object",
                            "properties": {
                                "mainIngredients": {
                                    "type": "array",
                                    "items": {"type": "string"},
                                },
                                "traceIngredients": {
                                    "type": "array",
                                    "items": {"type": "string"},
                                },
                            },
                            "required": ["mainIngredients", "traceIngredients"],
                            "additionalProperties": False,
                        },
                    }
                },
            },
        )
        response.raise_for_status()
        payload = response.json()
        output_text = payload.get("output_text") or _extract_output_text(payload)
        parsed = json.loads(output_text)
        return [
            *[
                IngredientEvidence(
                    text=value,
                    location=EvidenceLocation.MAIN_INGREDIENT,
                    source_span=value,
                )
                for value in parsed["mainIngredients"]
            ],
            *[
                IngredientEvidence(
                    text=value,
                    location=EvidenceLocation.TRACE_STATEMENT,
                    source_span=value,
                )
                for value in parsed["traceIngredients"]
            ],
        ]


def _extract_output_text(payload: dict[str, object]) -> str:
    output_items = payload.get("output", [])
    if not isinstance(output_items, list):
        raise ValueError("OpenAI returned an invalid output collection")
    for output in output_items:
        if not isinstance(output, dict):
            continue
        content_items = output.get("content", [])
        if not isinstance(content_items, list):
            continue
        for content in content_items:
            if isinstance(content, dict) and content.get("type") == "output_text":
                return str(content.get("text", ""))
    raise ValueError("OpenAI returned no structured output text")
