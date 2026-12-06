"""Bounded spelling candidates; never convert a guess into confirmed presence."""

import json
from importlib.resources import files

from .catalog import VOCABULARY, normalize
from .models import Restriction

PROTECTED_WORDS = frozenset(
    json.loads(files("app").joinpath("data/typo_protected_words.json").read_text())
) | frozenset(
    word for term in VOCABULARY for alias in term.aliases for word in normalize(alias).split()
)
OCR_VARIANTS = {
    "egg": ("pasteurised eg", "pasteurized eg"),
    "jaja": ("z6tkojaja",),
    "maka pszenna": ("makapsenna",),
    "soi": ("lecytyna z so", "lecytyny z so"),
}
TRACE_OCR_VARIANTS = {
    "eggs": ("eqgs",),
    "gluten": ("aluten",),
    "jaja": ("jajai", "jaa"),
    "milk": ("miltk",),
    # OCR fused an explicit "soję i seler" warning into one word.
    "seler": ("sojgiseler",),
    "sezam": ("nasiona sezi",),
    "soje": ("soie", "so je", "sojgiseler"),
}


def one_edit(word: str, target: str) -> bool:
    """One insertion/deletion/substitution or adjacent transposition, in O(n)."""
    if len(target) >= 5 and target.startswith("o") and word == "0" + target[1:]:
        return True
    if word == target or not word.isalpha() or min(len(word), len(target)) < 4:
        return False
    if abs(len(word) - len(target)) > 1:
        return False
    index = next(
        (i for i, (a, b) in enumerate(zip(word, target, strict=False)) if a != b),
        min(len(word), len(target)),
    )
    if len(word) == len(target):
        if (
            index + 1 < len(word)
            and word[index] == target[index + 1]
            and word[index + 1] == target[index]
            and word[index + 2 :] == target[index + 2 :]
        ):
            return True
        # Four-letter words only allow transposition (milk must not match silk).
        return (
            len(target) >= 5 and word[0] == target[0] and word[index + 1 :] == target[index + 1 :]
        )
    if len(target) < 5:
        return False
    if len(word) < len(target):
        return word[index:] == target[index + 1 :]
    return word[index + 1 :] == target[index:]


def _negated(words: list[str], start: int, end: int) -> bool:
    before = words[max(0, start - 2) : start]
    return bool(
        (before and before[-1] in {"without", "no", "bez"})
        or before in [["free", "from"], ["nie", "zawiera"]]
        or (end < len(words) and words[end] == "free")
    )


def spelling_suggestions(query: str) -> list[Restriction]:
    """Vocabulary terms one typo away from what a user typed; the user must pick one."""
    words = normalize(query).split()
    return [
        term
        for term in VOCABULARY
        if any(_one_word_apart(words, normalize(alias).split()) for alias in term.aliases)
    ]


def _one_word_apart(words: list[str], target: list[str]) -> bool:
    if len(words) != len(target):
        return False
    differences = [(a, b) for a, b in zip(words, target, strict=True) if a != b]
    return len(differences) == 1 and one_edit(*differences[0])


def has_typo_match(text: str, aliases: list[str], *, trace: bool = False) -> bool:
    words = text.split()
    positions: dict[str, list[int]] = {}
    split_positions: dict[str, list[int]] = {}
    for start, word in enumerate(words):
        positions.setdefault(word, []).append(start)
        if (
            start + 1 < len(words)
            and word.isalpha()
            and words[start + 1].isalpha()
            and word not in PROTECTED_WORDS
            and words[start + 1] not in PROTECTED_WORDS
        ):
            split_positions.setdefault(word + words[start + 1], []).append(start)
    for alias in {normalize(value) for value in aliases}:
        target = alias.split()
        if not target or not all(word.isalpha() for word in target):
            continue
        variants = OCR_VARIANTS.get(alias, ())
        if trace:
            variants += TRACE_OCR_VARIANTS.get(alias, ())
        for variant in variants:
            parts = variant.split()
            if any(
                words[i : i + len(parts)] == parts and not _negated(words, i, i + len(parts))
                for i in positions.get(parts[0], [])
            ):
                return True
        # Compare each distinct word once, then inspect only plausible positions.
        candidates = list(positions.get(target[0], [])) if len(target) > 1 else []
        for word, starts in positions.items():
            if word not in PROTECTED_WORDS and one_edit(word, target[0]):
                candidates.extend(starts)
        for start in candidates:
            end = start + len(target)
            if end <= len(words) and not _negated(words, start, end):
                differences = [
                    (a, b) for a, b in zip(words[start:end], target, strict=True) if a != b
                ]
                if len(differences) == 1:
                    word, expected = differences[0]
                    if word not in PROTECTED_WORDS and one_edit(word, expected):
                        return True
        if len(target) > 1:
            if any(not _negated(words, i, i + 1) for i in positions.get("".join(target), [])):
                return True
        elif len(alias) >= 5:
            if any(not _negated(words, i, i + 2) for i in split_positions.get(alias, [])):
                return True
            # OCR sometimes doubles the Polish conjunction and joins it to the
            # next allergen in a trace list, as in "SOJĘ iIMLEKO".
            joined = f"ii{alias}"
            if (
                trace
                and joined not in PROTECTED_WORDS
                and any(not _negated(words, i, i + 1) for i in positions.get(joined, []))
            ):
                return True
    return False
