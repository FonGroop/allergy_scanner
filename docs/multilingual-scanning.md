# Polish and English scanning

Both label OCR/manual input and barcode evidence are matched against the same
curated Polish/English vocabulary. Matching does not depend on the interface
language. The 14 existing allergen groups have Polish label forms, such as
`pszenna`, `mleczne`, and `sojowe`, as well as English names and synonyms.
Normalization handles capitalization, Polish diacritics (including omitted OCR
accents), whitespace, and a zero between letters in OCR words such as `S0J0WE`.
Matching still uses whole words/phrases; it does not infer arbitrary translations.
Unknown custom restrictions remain exact phrases. The profile editor explains
that users should add both spellings for ingredients outside the vocabulary.

The source is `backend/app/data/ingredient_vocabulary.json`. After changing it,
run `python3 tool/generate_ingredient_vocabulary.py` followed by
`dart format lib/domain/catalog/ingredient_vocabulary.g.dart`. A test verifies
that the generated Flutter vocabulary matches the backend data exactly.

Saved profiles are enriched at evaluation time by their stable restriction IDs.
Known older custom restrictions such as `custom:cukier` also match English sugar.
Editing profiles preserves custom IDs and aliases. No profile migration or
resave is required. New evaluations use rule set `eu14-pl-en-label-9`. Historical risk
decisions are not silently recalculated.

Barcode lookup combines ingredient tags, allergen/trace tags, and written
`ingredients_text_pl`, `ingredients_text_en`, and default ingredient text when
its declared language is Polish or English. Other written languages are ignored;
canonical ingredient/allergen tags remain usable. Explicit Polish/English absence
claims (such as “gluten-free”) do not count as positive ingredient matches.
See the [Open Food Facts product API](https://openfoodfacts.github.io/documentation/docs/Product-Opener/v2/products/get-product-by-code/).
Missing product data keeps the existing inconclusive-result behavior.

Results group findings into one card per restriction, including existing history.
Repeated evidence is collapsed; main ingredients and trace warnings stay separate.
Original label quotations remain visible for verification. Known database tags,
allergen labels, account actions, result explanations, and history filters use the
selected interface language. Polish and English are the only app languages;
the preference persists locally. External sign-in/camera UI can use the device's
language. Android crops use lossless PNG at up to 4096 pixels per side to
preserve fine print for on-device ML Kit. The app asks the user to compare the
recognized text with the package before confirming completeness.

Regression fixtures in `test/fixtures/multilingual_scans.json` are exercised by
both Dart and Python tests. Widget tests cover translated account/profile UI,
language persistence, custom restriction preservation, and duplicate result cards.

## Spelling and OCR tolerance

Exact text/alias/canonical matching runs first. A second pass proposes a possible
match for a curated ingredient with one missing, extra, replaced, or adjacent
swapped letter. Replacement requires the first letter to agree. Tokens must have
at least four letters; four-letter targets only allow a transposition. Numeric
additive codes are never fuzzily matched. OCR word splits/joins must concatenate
exactly; a whitespace repair cannot also introduce another spelling change.

Examples: `ckier`, `cukire`, `cukler`, and `cu kier` suggest sugar; `suger`
suggests sugar in English. `silk` does not suggest milk. Known vocabulary tokens
and the shared `typo_protected_words.json` list are not spell-corrected into a
different ingredient. Multiword aliases require all other words to agree.
Explicit absence contexts suppress typo candidates. Original evidence is never
rewritten. Candidates use `ambiguous` strength and a localized possible-match
explanation: alone they produce caution, while a separate exact positive still
produces danger. This also applies to old profiles such as `custom:cukier`.

Unknown exact-only custom phrases remain exact; canonical database tags are not
spell-corrected. This is deliberately bounded spelling tolerance, not a guarantee
of recognizing severely damaged OCR or arbitrary misspellings. Historic decisions
remain unchanged; rescan to apply the new rule set.

The matcher indexes word positions and compares distinct words to avoid repeating
edit-distance work on long OCR text. Python and Dart share regression fixtures and
protected-word data; regenerate the Dart catalog after either JSON file changes.

## Optional Cloudflare OCR correction

The server and offline app separate ingredient lists and trace warnings from
recognized nutrition headings. They accept specific OCR variations of trace
headings, including `može zawierać` and `rnay conta1n`, while preserving the
original ingredient evidence. English facility and shared equipment warnings,
`May be present`, `contains trace amounts of`, and Polish `możliwa obecność`
enter the trace section. Foreign ingredient headings, storage and preparation
instructions, and nutrition panels end the current section. Visible damage or an empty trace
statement keeps the scan incomplete, even after the user confirms the full
label. Direct and trace findings still appear when supported by the readable
text. The milk matcher checks plant phrases such as `cocoa butter` and
`mleko kokosowe` before looking for dairy in the surrounding text. The spelling
matcher keeps sulfate names distinct from sulphites.

Photo sources, Android text and scores for the newest test are in
[`backend/benchmarks/public_labels_round3`](../backend/benchmarks/public_labels_round3/README.md).

The optional hosted pass examines OCR words with known visual confusions, such
as `m1eko`. It sends up to eight individual words and their candidate spellings
from the shared vocabulary. The server validates the model's choices and keeps
accepted corrections as possible matches with the original quote. A four-second
deadline, provider rejection, or invalid response leaves the rule-based result
available.

Create a Workers AI token on a **Cloudflare Workers Free** account and set
`CLOUDFLARE_ACCOUNT_ID` and `CLOUDFLARE_API_TOKEN` in the private backend
`.env`. For Compose, use the private `backend/deploy/.env`. Keep the account on
the Free plan so Cloudflare stops requests at the daily allowance.
See [Workers AI REST setup](https://developers.cloudflare.com/workers-ai/get-started/rest-api/)
and [free usage limits](https://developers.cloudflare.com/workers-ai/platform/pricing/).

Use a held-out JSON array of at least 100 distinct Polish and English label
scans, with at least ten Android OCR samples in each language. Copy the raw text
from the Android scan review screen and annotate expected findings from the
package photo. Use non-personal test labels and include noisy negatives,
nutrition-only crops, absence claims, and trace warnings. Record the vocabulary
IDs by evidence section. For example, one entry could be:

```json
{
  "text": "Składniki: mąka pszenna. Może zawierać m1eko.",
  "language": "pl",
  "origin": "synthetic",
  "expected": {
    "mainIngredient": ["en:gluten"],
    "traceStatement": ["en:milk"]
  }
}
```

From the `backend` directory, run:

```sh
.venv/bin/python -m scripts.benchmark_label_correction /path/to/held-out-labels.json
```

The benchmark compares rules alone, GPT-OSS 20B, and Gemma 4 26B A4B. It prints
aggregate scores and selects GPT-OSS first if it reduces noisy-label misses by
at least 20%, adds zero false warnings, preserves all true rule-based warnings,
and completes at least 95% of provider calls with valid replies within three
seconds. It uses the same criteria for Gemma. Leave `ENABLE_LLM_FALLBACK=false`
when neither passes. After qualification, set `CLOUDFLARE_MODEL` to the reported
`qualified_model` and set `ENABLE_LLM_FALLBACK=true` on the test backend.
