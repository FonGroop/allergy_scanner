"""Score stored OCR against independently annotated public label photos."""

import argparse
import json
from collections import Counter
from pathlib import Path
from typing import TypedDict

from app.catalog import EU_ALLERGENS, normalize
from app.evaluator import evaluate
from app.models import DataQuality, EvidenceLocation, SafetyProfile, ScanSource
from app.parser import parse_label

PROFILE = SafetyProfile(subject_type="self", alias="Benchmark", restrictions=list(EU_ALLERGENS))
ALLERGEN_IDS = {term.id for term in EU_ALLERGENS}


class LabelCase(TypedDict):
    id: str
    language: str
    split: str
    ocr: dict[str, str]
    expected: dict[str, list[str]]
    ingredient_phrases: list[str]


class FindingDifference(TypedDict):
    id: str
    split: str
    missed: list[tuple[str, str]]
    unexpected: list[tuple[str, str]]


class Report(TypedDict):
    engine: str
    totals: dict[str, Counter[str]]
    differences: list[FindingDifference]


def score(cases: list[LabelCase], engine: str) -> Report:
    totals: dict[str, Counter[str]] = {}
    differences: list[FindingDifference] = []
    for case in cases:
        text = case["ocr"][engine]
        parsed = parse_label(text)
        result = evaluate(
            profile=PROFILE,
            source=ScanSource.LABEL_OCR,
            evidence=parsed.evidence,
            quality=DataQuality(is_complete=parsed.is_readable),
        )
        expected = {
            (term, section)
            for section, terms in case["expected"].items()
            for term in terms
            if term in ALLERGEN_IDS
        }
        predicted = {(m.restriction.id, m.evidence.location.value) for m in result.matches}
        missed = expected - predicted
        unexpected = predicted - expected
        absent = {term for term, _ in expected} - {term for term, _ in predicted}
        spans = [
            f" {normalize(item.text)} "
            for item in result.evidence
            if item.location == EvidenceLocation.MAIN_INGREDIENT
        ]
        anchors = {normalize(anchor) for anchor in case["ingredient_phrases"]}
        found = {phrase for phrase in anchors if any(f" {phrase} " in span for span in spans)}
        for group in (
            "all",
            case["split"],
            case["language"],
            f"{case['split']}-{case['language']}",
        ):
            counts = totals.setdefault(group, Counter())
            counts.update(
                photos=1,
                expected_findings=len(expected),
                correct_findings=len(expected & predicted),
                missed_findings=len(missed),
                unexpected_findings=len(unexpected),
                ingredient_phrases=len(anchors),
                ingredient_phrases_found=len(found),
                exact_labels=int(predicted == expected),
                no_conflict_for_missing_allergen=len(absent) if parsed.is_readable else 0,
            )
        if missed or unexpected:
            differences.append(
                {
                    "id": case["id"],
                    "split": case["split"],
                    "missed": sorted(missed),
                    "unexpected": sorted(unexpected),
                }
            )
    return {"engine": engine, "totals": totals, "differences": differences}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("corpus", type=Path)
    parser.add_argument("--engine", default="ml_kit_lossless4096")
    parser.add_argument("--split", choices=("tuning", "validation"))
    args = parser.parse_args()
    cases: list[LabelCase] = json.loads(args.corpus.read_text())
    if args.split:
        cases = [case for case in cases if case["split"] == args.split]
    print(json.dumps(score(cases, args.engine), ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
