import re
from dataclasses import dataclass

from .models import EvidenceLocation, IngredientEvidence

# Keep OCR variants restricted to whole trace phrases. The less specific
# Polish variants also need a sentence boundary or an explicit product prefix.
SECTION_MARKER = re.compile(
    r"(?<![a-ząćęłńóśźż0-9])(?:"
    r"(?P<trace>(?:m[o0][żzži2]e\s+(?:(?:dodatkowo|r[oó]wnie[żz])\s+)?"
    r"[zżź]a[wv]iera[ćcč](?:[ \t]*:?\s+[śs]ladowe\s+ilo[śs]ci)?|"
    r"produkt\s+no[żzž]e\s+zawiera[ćcč]|"
    r"produkt\s+mo[żz]e\s+znierat|"
    r"(?:^[ \t]*|(?<=[.!?])[ \t]*|produkt\s+)m[o0][żzž]e\s+"
    r"(?:zawiea[ćcč]|(?:dodatkowo\s+)?zawierat)|"
    r"mog[ąa]\s+wyst[ęe]powa[ćc]|mo[żzž]liwa\s+obecno[śs][ćc]|[śs]ladowe\s+ilo[śs]ci|"
    r"(?:m[a4]y|rnay)\s+(?:also\s+)?con?ta[i1l]n"
    r"(?:\s+trace(?:s|\s+amounts?)\s+of)?|"
    r"may\s+be\s+present(?=\s*:)|(?:contains?\s+)?trace(?:s|\s+amounts?)\s+of|"
    r"(?:produced|manufactured|packed|processed|made)\s+(?:in(?:\s*a)?\s+(?:facility|f[ao]ctory)|"
    r"on\s+(?:shared\s+)?equipment)|^[ \t]*that\s+(?:processes|handles))"
    r"(?![a-ząćęłńóśźż0-9])|"
    # A damaged declaration may run into the first allergen word.
    r"tracesof(?=nuts\b)|"
    r"m[o0][żzž]e\s+zaw[il1]er[ai](?=mlek|orzech|sezam|jaj)|"
    r"m[o0][żzži2]e\s+[zżź]a[wv]ierać(?=[a-ząćęłńóśźż]))|"
    r"(?P<main>(?:[it]?ngredients|ingredient\s+list|"
    r"(?:[sśş](?:k[łltkz]?|[i1l][klt]?)|k[łl])ad[nm][i1l]k[i1l]?|sk[łl]ad)"
    r"[ \t]*[:\-–]|^[ \t]*(?:[it]?ngredients|ingredient\s+list|sk[łl]adniki|sk[łl]ad)"
    r"[ \t]*[.]?[ \t]*(?=\r?\n|$)|"
    r"^[ \t]*ingredients[ \t]+(?!(?:you|in|listed|are|for)\b)(?=[a-z])|"
    r"^[ \t]*\((?:pl|en)\)[ \t]+|^[ \t]*---[ \t]*(?=\r?$))|"
    r"(?P<contains>(?:^[ \t]*|(?<=\.)[ \t]*)(?:contains|zawiera)[ \t]*:|"
    r"^[ \t]*contains[ \t]+(?=\S)(?!(?:less\s+than|more\s+than|at\s+least|up\s+to|traces)\b)|"
    r"allerg(?:y|en)\s+(?:advice|information)\s*[:.!]?\s*contains\b[ \t]*:?)|"
    r"(?P<nutrition>(?:nutrition(?:al)?\s+(?:facts|information|values?|declaration|table|"
    r"advice|typical\s+values|(?:per|in)\s+100\s*g)|"
    r"nutrition(?:als?)?[ \t]*(?=[:\r\n]|$)|"
    r"warto[śs][ćc]\s+od[żz]ywcza|warto[śs]ci\s+od[żz]ywcze|"
    r"informacja\s+o\s+warto[śs]ci\s+od[żz]ywczej)(?![a-ząćęłńóśźż0-9])|"
    r"^[ \t]*(?:energy|energia|warto[śs][ćc]\s+energetyczna)[ \t:]+"
    r"(?=\d+(?:[.,]\d+)?[ \t]*(?:kj|kcal)\b)|"
    r"^[ \t]*(?:(?:per|na|w)[ \t]+100[ \t]*g[ \t]*(?=[:\r\n]|$)|"
    r"100[ \t]*g[ \t]*(?=:|\r?\n[ \t]*(?:energy|energia|kj|kcal|\d))))|"
    r"(?P<other>(?:ingr[ée]dients|ingredientes|ingredienti|zutaten|sudedamosios\s+dalys)[ \t]*:|"
    r"(?:^[ \t]*|(?<=[.!?/])[ \t]*)\((?:de|fr|tr|lt|it|es)\)(?=\s|$)|"
    r"(?:best\s+before|distributed\s+by|naj?lepiej\s+spo[żz]y[ćc]\s+przed|"
    r"przechowywanie|storage|preparation|spos[oó]b\s+(?:przygotowania|przechowywania)|"
    r"cooking\s+instructions)[ \t]*:|"
    r"opa[kl]owanie\s+zawiera\s+(?:oko[łl]o\s+)?\d+\s+porcj[eęi]\b|"
    r"^[ \t]*(?:additional\s+information|propozycja[ \t]*podania|serving\s+suggestion|"
    r"warunki\s+przechowywania)"
    r"[ \t]*[.:!]?[ \t]*(?=\r?\n|$)))",
    re.IGNORECASE | re.MULTILINE,
)
TRACE_END = re.compile(
    r"(?<=\.)\s+(?:odpowiedni[aeoy]\s+dla|suitable\s+for|"
    r"excessive\s+consumption|store\s+(?:at|in))\b|"
    r"^[ \t]*(?:gb|uk|pl|en)[ \t]+(?=[a-ząćęłńóśźż]{2})",
    re.IGNORECASE | re.MULTILINE,
)
LETTERS = "a-ząćęłńóśźż"
# A zero between letters is already handled by catalog normalization.
OCR_WORD = re.compile(rf"(?<!\w)[{LETTERS}]+(?:[013458|][{LETTERS}]+)+(?!\w)", re.IGNORECASE)
UNREADABLE = re.compile(
    rf"[�□■…]|\.{{3}}|[#?]{{2}}|\[\s*\?\s*\]|"
    rf"(?<!\S)\?(?!\S)|(?<=[{LETTERS}])[#?]|[{LETTERS}][01]/[01][{LETTERS}]|"
    r"\blecytyn[ay]?\s+(?:\(\s*)?z\s+s[01o]\b",
    re.IGNORECASE,
)
UNREADABLE_TRACE = re.compile(r"\bsrem(?=[ \t]*[.,;]|[\r\n]|$)", re.IGNORECASE)
READABLE_WORD = re.compile(rf"[{LETTERS}]{{2}}", re.IGNORECASE)


@dataclass(frozen=True)
class ParsedLabel:
    evidence: list[IngredientEvidence]
    is_readable: bool


def parse_label(raw_text: str) -> ParsedLabel:
    evidence: list[IngredientEvidence] = []
    section = "main"
    start = 0
    has_main_text = False
    has_unbalanced_group = False
    has_empty_trace_list = False

    def add_span(end: int) -> None:
        nonlocal has_main_text, has_unbalanced_group, has_empty_trace_list
        if section in {"nutrition", "other"}:
            return
        location = (
            EvidenceLocation.TRACE_STATEMENT
            if section == "trace"
            else EvidenceLocation.MAIN_INGREDIENT
        )
        span = raw_text[start:end]
        if location == EvidenceLocation.TRACE_STATEMENT:
            # A separate suitability statement or another language's ingredients
            # heading is outside the trace list, even when OCR merges the blocks.
            boundary = TRACE_END.search(span)
            if boundary:
                span = span[: boundary.start()]
        has_unbalanced_group |= not _has_balanced_groups(span)
        items = _split(span, location)
        evidence.extend(items)
        if section == "main":
            has_main_text |= any(READABLE_WORD.search(item.text) for item in items)
        elif section == "trace":
            has_empty_trace_list |= not any(READABLE_WORD.search(item.text) for item in items)

    # OCR line wraps can occur inside a heading. Another ingredients or trace
    # heading can also follow a nutrition panel on a multilingual package.
    for marker in SECTION_MARKER.finditer(raw_text):
        add_span(marker.start())
        section = marker.lastgroup or "main"
        start = marker.end()
    add_span(len(raw_text))
    has_damage = (
        has_unbalanced_group
        or has_empty_trace_list
        or any(
            UNREADABLE.search(item.text)
            or (
                item.location == EvidenceLocation.TRACE_STATEMENT
                and UNREADABLE_TRACE.search(item.text)
            )
            or any(
                any(char in match[0] for char in "13458|") for match in OCR_WORD.finditer(item.text)
            )
            for item in evidence
        )
    )
    return ParsedLabel(evidence, is_readable=has_main_text and not has_damage)


def parse_deterministically(raw_text: str) -> list[IngredientEvidence]:
    return parse_label(raw_text).evidence


def _has_balanced_groups(text: str) -> bool:
    expected: list[str] = []
    for char in text:
        if char in "([":
            expected.append(")" if char == "(" else "]")
        elif char in ")]" and (not expected or expected.pop() != char):
            return False
    return not expected


def _split(text: str, location: EvidenceLocation) -> list[IngredientEvidence]:
    spans: list[str] = []
    depth = 0
    start = 0
    for index, char in enumerate(text):
        if char in "([":
            depth += 1
        elif char in ")]":
            depth = max(0, depth - 1)
        elif depth == 0 and char in ",;•":
            if (
                char == ","
                and 0 < index < len(text) - 1
                and text[index - 1].isdigit()
                and text[index + 1].isdigit()
            ):
                continue
            spans.append(text[start:index])
            start = index + 1
    spans.append(text[start:])

    evidence = []
    for span in spans:
        original = span.strip().lstrip(" :-–").lstrip()
        if not original.startswith("..."):
            original = original.lstrip(".").lstrip()
        # Preserve ellipses as a sign that part of the label could be missing.
        if not original.endswith("..."):
            original = original.rstrip(" .:-–").rstrip()
        value = re.sub(r"\s+", " ", original)
        if len(value) >= 2 or UNREADABLE.search(value):
            evidence.append(IngredientEvidence(text=value, location=location, source_span=original))
    return evidence
