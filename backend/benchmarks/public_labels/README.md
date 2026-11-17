# Public Polish and English label benchmark

The corpus contains 38 distinct Open Food Facts package photos, 19 per language.
The Polish cases came from Open Food Facts product search and the English cases
from the Open Food Facts ingredient-detection dataset. Each case records the
public image URL, SHA-256 hash, expected allergens by section, and several
ingredient phrases. The annotations use the visible packaging and a second
OCR reading. Product database tags helped find photos and were not used as
the expected results. Credit for the source images goes to the Open Food Facts
contributors. [Image dataset](https://openfoodfacts.github.io/openfoodfacts-server/api/aws-images-dataset/)
· [Ingredient-detection dataset](https://huggingface.co/datasets/openfoodfacts/ingredient-detection)

Android OCR used the app's `NativeOcrService` and bundled ML Kit 16.0.1 on a
physical phone. The source photos were resized to fit within 4096 pixels and
converted to lossless PNG before OCR. Apple Vision on macOS supplied a second
reading using its accurate recognition mode and the supported Polish and
English languages. Both runs used public photos as provided, with no manual
cropping during the run. The corpus stores the OCR text, not copies of the
images.

## Android results

An allergen counts as correct when it is in the annotated section. Putting a
trace in the ingredient list counts as one missed trace and one unexpected
direct finding. Ingredient phrase coverage tests the selected phrases after
case, accent, and whitespace normalization. It does not count every printed
ingredient or measure character accuracy.

| Measure on all 38 photos | Rule set 6 | Revised rule set 7 |
| --- | ---: | ---: |
| Correctly placed allergen findings | 110 of 129 | 124 of 129 |
| Unexpected findings | 24 | 7 |
| Labels with all allergen findings correct | 26 of 38 | 34 of 38 |
| Selected ingredient phrases found | 89 of 124 | 90 of 124 |
| Missed allergens that can return “No conflict detected” after confirmation | 3 | 2 |

The first 26 photos guided the initial changes. On the 12 photos held back
by a fixed barcode hash, the first revision still placed 30 of 40 findings
correctly. After inspecting those 12 cases and adjusting the OCR rules, the
retest placed 40 of 40 correctly, with zero unexpected findings. That last
score is a retest of known failures. The earlier 60 Android scans still had
152 of 163 correct allergen findings. The one previously observed missed
allergen that could clear after confirmation now produces an inconclusive
result on that earlier set.

## Error analysis

- Cocoa butter and coconut milk were mistaken for dairy. The matcher now
  excludes those complete phrases and continues looking for separate dairy
  ingredients. It also recognizes butterfat as dairy.
- A French or German ingredient heading could inherit the preceding trace
  section. The parser now ends the current section there and resumes when it
  sees a supported heading. It also stops at recognizable noningredient
  headings, including serving suggestions.
- Broken Polish headings such as `mo2e zawierać` and `może zavierać` put trace
  allergens in the ingredient list. Specific OCR variations now preserve the
  trace section. Facility warnings such as `manufactured ina facility` also
  produce trace findings, including a continuation line after a direct
  `Contains` statement.
- Common Polish words such as `jako` and `małe` could look one edit away from
  an allergen. These words now stay outside spelling correction. Empty trace
  statements and specific visibly damaged words prompt review.
- Remaining Android misses include `say` for soy and very damaged sesame
  text. A curved, bilingual gingerbread label also came back in the wrong
  reading order and accounts for six of the seven unexpected findings. The
  parser continues to use readable evidence and leaves these missing words
  unresolved.

Run the revised rules from `backend` using the stored OCR. This run uses no
network or model credentials.

```sh
.venv/bin/python -m scripts.benchmark_public_labels benchmarks/public_labels/corpus.json
.venv/bin/python -m scripts.benchmark_public_labels benchmarks/public_labels/corpus.json --engine apple_vision
```

`results.json` records the baseline, initial validation, and post-review
retest for both OCR engines, with aggregate counts and per-photo errors.
