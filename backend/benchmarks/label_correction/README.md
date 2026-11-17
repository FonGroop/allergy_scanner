# Label correction benchmark

The local `android.json` file contains 60 raw OCR outputs from the connected Android phone and is kept with the original project.
The capture used the app’s bundled ML Kit Latin recognizer version 16.0.1
on the package photos in `praca_dyplomowa/label_data/images`. One alternate
crop of the same product was excluded. The annotations map the corresponding
`ingredient_text` references to the app’s vocabulary by ingredient and trace
section. The set contains 59 Polish labels and one English label. The photos
stay in the original project.

`synthetic.json` contains 80 authored cases, 40 in each language. It includes
recoverable visual substitutions, damaged words outside the correction rules,
nutrition-only crops, absence claims, trace warnings, and clean controls.

Run both diagnostic suites from `backend` with `CLOUDFLARE_ACCOUNT_ID` and
`CLOUDFLARE_API_TOKEN` set for a Workers AI Free account.

```sh
.venv/bin/python -m scripts.benchmark_label_correction --diagnostic benchmarks/label_correction/android.json
.venv/bin/python -m scripts.benchmark_label_correction --diagnostic benchmarks/label_correction/synthetic.json
```

The result files record the November 11, 2026 run from the test server. Each
finding is a vocabulary ID and evidence section. A finding moved between the
ingredient list and the trace warning counts as one miss and one unexpected
finding. The synthetic recovery percentages use the 60 misses on inputs the
parser classified as noisy. The speed criterion includes every attempted call
and requires a valid reply within three seconds.

| Model | Recovered noisy warnings | New false warnings | Valid replies within 3 seconds |
| --- | ---: | ---: | ---: |
| GPT-OSS 20B | 4 of 60 (6.7%) | 0 | 34 of 37 (91.9%) |
| Gemma 4 26B A4B | 19 of 60 (31.7%) | 0 | 23 of 37 (62.2%) |

The Android suite triggered zero provider calls. The parser missed 62 expected
findings and returned 42 findings absent from the annotations. It failed to
recognize a trace heading on 10 of the 24 labels with an annotated trace
warning. Examples include `može zawierać` (`IMG_7450`), `noże zawierać`
(`IMG_7461`), and `MOŻE ZAWIERAČ` (`photo_25`). The current model only sees
eligible individual words after the parser has assigned their sections.

The diagnostic flag always reports `qualified_model` as `null`. A qualification
run uses at least 100 distinct labeled inputs, including at least ten genuine
Android OCR samples per language. These corpora together are nine English
Android scans short of that requirement.

## Parser update

The same 60 Android labels were scored again after the trace heading update.
These labels informed the update, so this comparison measures regression
coverage on the known examples.

| Android benchmark measure | Rule set 4 | Rule set 5 |
| --- | ---: | ---: |
| Missed findings | 62 | 33 |
| Findings absent from the annotations | 42 | 16 |
| Labels with annotated traces but no recognized heading | 10 of 24 | 1 of 24 |

Rule set 5 preserved all previously correct findings and introduced zero new
unexpected findings in the Android suite. Findings on the 80 synthetic cases
were identical. The Android suite still had zero words eligible for Cloudflare
correction.

## Android image settings

The November 15 run used ML Kit 16.0.1 on the same phone and label photos. The
benchmark resized and re-encoded whole photos to simulate the crop settings.
It also tried grayscale and 1.35× contrast. All variants used rule set 6 and
the same 60 annotations. Ingredient phrase coverage counts normalized phrases
that appeared verbatim in the reference transcriptions. Allergen matches count
an allergen in its annotated ingredient or trace section.

| Image fed to ML Kit | Ingredient phrases of 716 | Correct allergen findings of 163 | Unexpected allergen findings | Median OCR time |
| --- | ---: | ---: | ---: | ---: |
| JPEG at 2560 px | 518 | 143 | 11 | 379 ms |
| Original | 515 | 152 | 5 | 456 ms |
| JPEG at 3200 px | 515 | 141 | 13 | 366 ms |
| Grayscale and contrast at 2560 px | 502 | 134 | 15 | 353 ms |
| Grayscale and contrast at 3200 px | 503 | 136 | 14 | 399 ms |

The Android app now requests lossless PNG crops up to 4096 pixels per side to
preserve the pixels in the selected area. This size accommodates every photo in
the test set at its original resolution. The table measures the original-image
OCR and simulated crops, so it does not establish the same scores for crops
selected interactively in the new build.

With the original OCR text, rule set 6 finds 152 of 163 annotated allergen
occurrences, up from 148 with rule set 5 and 119 with rule set 4. The clean
reference transcriptions yield 162 of 163. On the original OCR text, the number
of missed allergens that could still give a single-allergen profile “No conflict
detected” after confirmation fell from 10 to one.
