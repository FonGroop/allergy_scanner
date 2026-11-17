import json
import re
import unicodedata
from importlib.resources import files

from .models import Restriction, RestrictionKind


def normalize(value: str) -> str:
    text = unicodedata.normalize("NFKD", value.lower().replace("ł", "l"))
    text = "".join(char for char in text if not unicodedata.combining(char))
    text = re.sub(r"(?<=[a-z])0(?=[a-z])", "o", text)
    return re.sub(r"[^a-z0-9]+", " ", text).strip()


_TERMS = json.loads(files("app").joinpath("data/ingredient_vocabulary.json").read_text())
VOCABULARY = tuple(
    Restriction(id=term["id"], display_name=term["en"], kind=term["kind"], aliases=term["aliases"])
    for term in _TERMS
)
EU_ALLERGENS = tuple(item for item in VOCABULARY if item.kind == RestrictionKind.EU_ALLERGEN)
CATALOG_BY_ID = {item.id: item for item in VOCABULARY}
_NAMES = {term["id"]: {"en": term["en"], "pl": term["pl"]} for term in _TERMS}


def by_text(value: str) -> Restriction | None:
    query = normalize(value)
    return next(
        (item for item in VOCABULARY if any(normalize(a) == query for a in item.aliases)), None
    )


def current_restriction(restriction: Restriction) -> Restriction | None:
    return CATALOG_BY_ID.get(restriction.id) or (
        by_text(restriction.display_name)
        if restriction.kind == RestrictionKind.CUSTOM_AVOID
        else None
    )


def localized(restriction: Restriction, locale: str) -> Restriction:
    names = _NAMES.get(restriction.id)
    return restriction.model_copy(
        update={
            "display_name": names.get(locale, names["en"]) if names else restriction.display_name
        }
    )
