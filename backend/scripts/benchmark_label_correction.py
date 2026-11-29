"""Compare the deterministic parser and both Cloudflare models on held-out labels."""

import argparse
import asyncio
import json
import re
from collections import Counter
from collections.abc import Sequence
from dataclasses import dataclass
from math import ceil
from pathlib import Path
from time import monotonic
from typing import Literal

import httpx
from pydantic import BaseModel, ConfigDict, Field, TypeAdapter, ValidationError

from app.catalog import VOCABULARY
from app.evaluator import evaluate
from app.label_correction import CloudflareLabelCorrector, CorrectionUnavailable
from app.models import (
    DataQuality,
    EvidenceLocation,
    IngredientCorrection,
    SafetyProfile,
    ScanSource,
)
from app.parser import ParsedLabel, parse_label
from app.settings import Settings

MODELS = ("@cf/openai/gpt-oss-20b", "@cf/google/gemma-4-26b-a4b-it")
PROFILE = SafetyProfile(subject_type="self", alias="Benchmark", restrictions=list(VOCABULARY))
VOCABULARY_IDS = {term.id for term in VOCABULARY}
type Finding = tuple[str, EvidenceLocation]


class LabelCase(BaseModel):
    model_config = ConfigDict(extra="forbid", hide_input_in_errors=True)

    id: str | None = Field(default=None, min_length=1, max_length=120)
    text: str = Field(min_length=2, max_length=50_000, repr=False)
    language: Literal["pl", "en"]
    origin: Literal["android", "ios", "synthetic"]
    expected: dict[EvidenceLocation, set[str]]


@dataclass(frozen=True)
class ScoredLabel:
    parsed: ParsedLabel
    expected: set[Finding]
    baseline: set[Finding]


def load_corpus(path: Path, *, diagnostic: bool = False) -> list[LabelCase]:
    try:
        cases = TypeAdapter(list[LabelCase]).validate_json(path.read_bytes())
    except (OSError, ValidationError):
        raise SystemExit("Could not read the benchmark corpus or its format was invalid.") from None

    if not cases or len({case.text.strip() for case in cases}) != len(cases):
        raise SystemExit("Supply a nonempty corpus of distinct scans.")
    if not diagnostic:
        if len(cases) < 100:
            raise SystemExit("Supply at least 100 distinct held-out scans.")
        for language in ("pl", "en"):
            if sum(case.language == language and case.origin == "android" for case in cases) < 10:
                raise SystemExit(f"Supply at least 10 real Android OCR cases for {language}.")
    if any(ids - VOCABULARY_IDS for case in cases for ids in case.expected.values()):
        raise SystemExit("Expected findings must use IDs from the ingredient vocabulary.")
    return cases


def findings(parsed: ParsedLabel, corrections: Sequence[IngredientCorrection] = ()) -> set[Finding]:
    result = evaluate(
        profile=PROFILE,
        source=ScanSource.LABEL_OCR,
        evidence=parsed.evidence,
        quality=DataQuality(is_complete=parsed.is_readable),
        corrections=corrections,
    )
    return {(match.restriction.id, match.evidence.location) for match in result.matches}


async def compare(
    labels: list[ScoredLabel], settings: Settings, client: httpx.AsyncClient
) -> dict[str, int | float | bool | dict[str, int] | None]:
    corrector = CloudflareLabelCorrector(settings, client)
    durations: list[float] = []
    failure_reasons: Counter[str] = Counter()
    fast_valid = abstentions = baseline_missed = missed = new_false = lost_true = recovered = 0
    for label in labels:
        start = monotonic()
        try:
            corrections = await corrector.suggest(label.parsed.evidence)
        except CorrectionUnavailable as error:
            durations.append(monotonic() - start)
            failure_reasons[str(error)] += 1
            corrections = []
        else:
            if corrections is not None:
                elapsed = monotonic() - start
                durations.append(elapsed)
                fast_valid += elapsed <= 3
                abstentions += not corrections

        predicted = findings(label.parsed, corrections) if corrections else label.baseline
        new_false += len(predicted - label.expected - label.baseline)
        lost_true += len((label.baseline & label.expected) - predicted)
        recovered += len((predicted & label.expected) - label.baseline)
        if not label.parsed.is_readable:
            baseline_missed += len(label.expected - label.baseline)
            missed += len(label.expected - predicted)

    improvement = (baseline_missed - missed) / baseline_missed if baseline_missed else None
    attempts = len(durations)
    fast_rate = fast_valid / attempts if attempts else None
    p95 = sorted(durations)[ceil(attempts * 0.95) - 1] if attempts else None
    return {
        "provider_attempts": attempts,
        "provider_failures": failure_reasons.total(),
        "provider_failure_reasons": dict(failure_reasons),
        "provider_abstentions": abstentions,
        "provider_p95_seconds": round(p95, 3) if p95 is not None else None,
        "valid_within_three_seconds_fraction": fast_rate,
        "noisy_missed_warnings_rules": baseline_missed,
        "noisy_missed_warnings_with_model": missed,
        "relative_reduction_in_misses": improvement,
        "new_false_warnings": new_false,
        "lost_true_warnings": lost_true,
        "recovered_warnings": recovered,
        "passes": (
            improvement is not None
            and improvement >= 0.20
            and new_false == lost_true == 0
            and fast_rate is not None
            and fast_rate >= 0.95
        ),
    }


async def run(cases: list[LabelCase], settings: Settings, *, diagnostic: bool = False) -> None:
    labels = []
    for case in cases:
        parsed = parse_label(case.text)
        expected = {(term, location) for location, terms in case.expected.items() for term in terms}
        labels.append(ScoredLabel(parsed, expected, findings(parsed)))

    async with httpx.AsyncClient() as client:
        models = {
            model: await compare(
                labels,
                settings.model_copy(
                    update={"enable_llm_fallback": True, "cloudflare_model": model}
                ),
                client,
            )
            for model in MODELS
        }
    report = {
        "cases": len(cases),
        "diagnostic_only": diagnostic,
        "languages": dict(Counter(case.language for case in cases)),
        "origins": dict(Counter(case.origin for case in cases)),
        "rules": {
            "missed_warnings": sum(len(label.expected - label.baseline) for label in labels),
            "false_warnings": sum(len(label.baseline - label.expected) for label in labels),
        },
        "models": models,
        "qualified_model": (
            None
            if diagnostic
            else next((model for model in MODELS if models[model]["passes"]), None)
        ),
    }
    print(json.dumps(report, indent=2))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("corpus", type=Path)
    parser.add_argument("--diagnostic", action="store_true", help="Run without qualifying a model.")
    args = parser.parse_args()
    cases = load_corpus(args.corpus, diagnostic=args.diagnostic)
    settings = Settings()
    if not settings.cloudflare_api_token.get_secret_value() or not re.fullmatch(
        r"[0-9a-fA-F]{32}", settings.cloudflare_account_id
    ):
        raise SystemExit("Set CLOUDFLARE_ACCOUNT_ID and CLOUDFLARE_API_TOKEN on a Free account.")
    asyncio.run(run(cases, settings, diagnostic=args.diagnostic))


if __name__ == "__main__":
    main()
