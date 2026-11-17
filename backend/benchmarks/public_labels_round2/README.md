# Second public label benchmark

The corpus contains 36 new product photos, 18 Polish and 18 English. None
shares a barcode or image hash with the first public corpus. The Polish
photos came from Open Food Facts product search and the English photos from
its ingredient-detection dataset. Both come from photos supplied by Open Food
Facts contributors. Each case records the source image, its hash, the allergen
annotations, OCR output, and selected ingredient phrases. [Image dataset](https://openfoodfacts.github.io/openfoodfacts-server/api/aws-images-dataset/)
· [Ingredient-detection dataset](https://huggingface.co/datasets/openfoodfacts/ingredient-detection)

Android used the app’s native OCR service on a physical phone, with lossless
images fitting within 4096 pixels per side. Apple Vision on macOS supplied a
second reading. Annotations use the visible label and reference readings.
We score declared ingredients and trace allergens in the supported languages.
Cereal findings require a named cereal or an explicit gluten declaration.

## Android results

| Measure on all 36 photos | Rule set 7 | First revision | Final retest |
| --- | ---: | ---: | ---: |
| Correctly placed allergen findings | 96 of 122 | 109 of 122 | 114 of 122 |
| Unexpected findings | 27 | 13 | 8 |
| Labels with all allergen findings correct | 22 of 36 | 28 of 36 | 29 of 36 |
| Selected ingredient phrases found | 77 of 101 | 77 of 101 | 77 of 101 |
| Missed allergens that can return “No conflict detected” after confirmation | 2 | 0 | 0 |

The first revision used 24 tuning photos. The 12 photo validation split used
a fixed barcode hash before the first score. It improved from 29 to 31 of 40
allergen findings on its first run. After inspecting those errors, the final
retest reached 36 of 40. This last score includes fixes based on the validation
photos. A wrong section counts as one missed finding and one unexpected
finding. Ingredient coverage uses selected phrases and does not measure every
ingredient on the label.

Rule set 8 also kept the prior Android benchmark totals at 124 of 129 for the
first public set and 152 of 163 for the earlier 60 photos. Using Apple Vision
text on the new photos, the same rule changes improved the score from 104 to
121 of 122 correctly placed findings.

## Mistakes and fixes

- `May be present`, `may also contain`, and `manufactured on equipment` now
  start trace warnings. `Produced in a foctory` also works when OCR misreads
  “factory.” [Precautionary allergen statements](https://www.foodstandards.gov.au/consumer/labelling/allergen-labelling)
- Polish trace headings can join the first allergen word or include a phrase
  such as `śladowe ilości`. The rules handle those forms and keep narrow OCR
  spelling repairs, such as `soie`, at possible-match strength.
- Packaging counts, foreign-language dividers, and nutrition headings stop an
  earlier trace section. This keeps text from the next block out of the warning.
- The spelling matcher keeps sulfate names distinct from sulphites.
- OCR still missed individual words and reversed portions of two long
  bilingual lists. Some correctly read allergens therefore still landed in the
  wrong section. All revisions received the same OCR text.

Replay the stored scans from `backend`.

```sh
.venv/bin/python -m scripts.benchmark_public_labels benchmarks/public_labels_round2/corpus.json
.venv/bin/python -m scripts.benchmark_public_labels benchmarks/public_labels_round2/corpus.json --engine apple_vision
```

`results.json` contains the baseline, the first pass before reviewing the
validation set, the final retest, and the previous benchmark comparisons.
