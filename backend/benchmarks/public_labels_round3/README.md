# Third public label benchmark

This round uses 56 real package photos: 25 Polish and 31 English. No barcode
or image SHA-256 occurs in the earlier public corpora. Polish labels came
from Open Food Facts product search across biscuits, cereals, desserts and
sauces. English labels came from the Open Food Facts ingredient-detection
test snapshot `9f5f92ad195be565cfc582541f6a426079241b50`, with deliberate
coverage of both ingredient declarations and trace warnings. The corpus
records each source image, uploader where available, and SHA-256.
[Open Food Facts image archive](https://openfoodfacts.github.io/openfoodfacts-server/api/aws-images-dataset/)
· [Ingredient-detection dataset](https://huggingface.co/datasets/openfoodfacts/ingredient-detection)

Expected findings were annotated using a separate Apple Vision reading as a
reference, with direct photo checks where the reading was unclear or where a
discrepancy needed adjudication. An annotation describes text on the actual
package, not the ingredients of a similarly named product or a barcode record.
Each case also has selected phrases from the ingredient list. The sample is
deliberately varied; it is not a random sample of retail packages.

The images were converted to lossless PNG at up to 4096 pixels per side and
read on a physical Android phone (M2010J19CG) using the app's bundled ML Kit
Latin model (16.0.1). The original app was restored after capture. This tests
photo-to-text recognition on existing images and analysis of the extracted
text; it does not measure live camera framing or focus.

## Results with the current Android OCR setting

| Measure on all 56 photos | Rules 8 | Rules 9 |
| --- | ---: | ---: |
| Expected allergens matched in the right section | 142 of 169 | 166 of 169 |
| Unexpected findings, including wrong sections | 17 | 0 |
| Labels with every expected finding and no unexpected findings | 38 of 56 | 55 of 56 |
| Selected ingredient phrases captured | 118 of 159 | 118 of 159 |
| Missed allergens that could show “No conflict detected” after confirmation | 4 | 0 |

Nine photos per language were reserved by a fixed barcode hash before rule
tuning. The first tuned revision and the baseline both scored 41 of 43 on
those 18 photos. After reviewing the two remaining errors, the final retest
scored 43 of 43. The final score includes changes informed by the reserved
set. The final Android result was 87 of 87 findings on Polish labels and 79
of 82 on English labels. The three misses were on one multilingual photo
whose trace words were fused or badly garbled. The scan remained incomplete.
The offline Flutter and backend analyzers produced the same findings across
all 56 photos. The 38 and 36 earlier public photos and the 60 earlier local
Android photos kept identical benchmark results.

## What changed

- “Contains trace amounts of” and “Możliwa obecność” now open a trace section.
  The parser recognizes several specific heading errors and stops a trace
  section before storage instructions or the next language's product title.
- A stray `100 g` inside OCR output no longer ends the ingredient list unless
  there is a nearby nutrition cue. This matters when the OCR interleaves
  adjacent panels.
- The matcher ignores weak spelling similarities to words such as `carb`,
  `pectns` and `Kraków`. Narrow OCR repairs such as `pasteurised eg` and
  `lecytyny (z so)` remain possible matches and retain the original quote.
  Severely damaged warning text can keep a scan incomplete.

## OCR comparison

| Reading used with rules 9 | Correct findings | Unexpected findings | Selected phrases |
| --- | ---: | ---: | ---: |
| Current Android reading | 166 of 169 | 0 | 118 of 159 |
| Android blocks sorted top to bottom | 166 of 169 | 0 | 123 of 159 |
| Android grayscale and higher contrast | 148 of 169 | 15 | 117 of 159 |
| Apple Vision reference | 166 of 169 | 1 | 155 of 159 |

Sorting by block position improved phrase coverage slightly without recovering
any additional allergens on this corpus. It was not adopted as the default
because it still needs checking on a wider set of multi-column labels.
The contrast pass had a median of 712 ms including the bitmap conversion,
versus 530 ms for the current recognition pass, and missed more allergens.
Rules 9 leave the Android OCR setting unchanged. No OCR model was retrained.

Replay the captured scans from `backend`.

```sh
.venv/bin/python -m scripts.benchmark_public_labels benchmarks/public_labels_round3/corpus.json
.venv/bin/python -m scripts.benchmark_public_labels benchmarks/public_labels_round3/corpus.json --engine ml_kit_top_down
```

`results.json` includes per-language and per-split results, the first reserved
set run, the final retest and the comparisons with previous rounds.
