import json
from pathlib import Path

import pytest

from app.models import EvidenceLocation
from app.parser import parse_label

CASES = json.loads((Path(__file__).parents[2] / "test/fixtures/label_sections.json").read_text())


@pytest.mark.parametrize("case", CASES, ids=[case["name"] for case in CASES])
def test_shared_label_sections(case: dict) -> None:
    result = parse_label(case["text"])
    assert result.is_readable is case["readable"]
    assert [
        item.source_span
        for item in result.evidence
        if item.location == EvidenceLocation.MAIN_INGREDIENT
    ] == case["main"]
    assert [
        item.source_span
        for item in result.evidence
        if item.location == EvidenceLocation.TRACE_STATEMENT
    ] == case["trace"]
