"""Generate the synchronous Dart catalog from the backend's shared PL/EN vocabulary.

Run: python3 tool/generate_ingredient_vocabulary.py
Then: dart format lib/domain/catalog/ingredient_vocabulary.g.dart
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
items = json.loads((ROOT / "backend/app/data/ingredient_vocabulary.json").read_text())


def quote(value: str) -> str:
    return json.dumps(value, ensure_ascii=False).replace("$", r"\$")


lines = [
    "// GENERATED from backend/app/data/ingredient_vocabulary.json.",
    "// Regenerate with tool/generate_ingredient_vocabulary.py; do not edit.",
    "part of 'ingredient_vocabulary.dart';",
    "const _terms = <IngredientTerm>[",
]
for item in items:
    aliases = ", ".join(quote(alias) for alias in item["aliases"])
    lines.append(
        f"IngredientTerm(id: {quote(item['id'])}, "
        f"kind: RestrictionKind.{item['kind']}, "
        f"en: {quote(item['en'])}, pl: {quote(item['pl'])}, aliases: [{aliases}]),"
    )
lines.append("];")
guards = json.loads((ROOT / "backend/app/data/typo_protected_words.json").read_text())
lines.append("const _typoProtectedWords = <String>{" + ", ".join(quote(word) for word in guards) + "};")
(ROOT / "lib/domain/catalog/ingredient_vocabulary.g.dart").write_text("\n".join(lines) + "\n")
