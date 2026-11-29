"""Compare server OCR layouts and Android fallback on the same public label photos."""

import argparse
import hashlib
import io
import json
import shutil
import statistics
from collections import Counter
from pathlib import Path
from time import perf_counter

import httpx
from PIL import Image, ImageOps

from app.label_ocr import LAYOUT_MODES, InvalidLabelImage, OcrUnavailable, recognize_label
from scripts.benchmark_public_labels import score


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("corpus", type=Path)
    parser.add_argument("--cache", type=Path, required=True, help="Public original photos by hash")
    args = parser.parse_args()
    if not shutil.which("tesseract"):
        parser.error("Install Tesseract with pol and eng language data")
    cases = json.loads(args.corpus.read_text())
    args.cache.mkdir(parents=True, exist_ok=True)
    timings: dict[str, list[float]] = {}
    failures: Counter[str] = Counter()
    with httpx.Client(timeout=30, follow_redirects=True) as client:
        for case in cases:
            digest = case["sha256"]
            cached = args.cache / digest
            if cached.exists():
                original = cached.read_bytes()
            else:
                response = client.get(case["dataset_url"])
                response.raise_for_status()
                original = response.content
            if hashlib.sha256(original).hexdigest() != digest:
                raise ValueError(f"Image hash mismatch for {case['id']}")
            if not cached.exists():
                cached.write_bytes(original)
            with Image.open(io.BytesIO(original)) as source:
                crop = ImageOps.exif_transpose(source)
                crop.thumbnail((2560, 2560), Image.Resampling.LANCZOS)
                output = io.BytesIO()
                crop.convert("RGB").save(output, "JPEG", quality=94)
            for layout in LAYOUT_MODES.values():
                key = f"tesseract_psm_{layout}"
                start = perf_counter()
                try:
                    text = recognize_label(output.getvalue(), psm=layout)
                except (InvalidLabelImage, OcrUnavailable):
                    failures[key] += 1
                    text = ""
                timings.setdefault(key, []).append((perf_counter() - start) * 1000)
                case["ocr"][key] = text
                case["ocr"][f"{key}_with_fallback"] = text or case["ocr"]["ml_kit_top_down"]
    for name in ["ml_kit_top_down", *timings, *(f"{key}_with_fallback" for key in timings)]:
        report: dict[str, object] = {"engine": name, "scores": score(cases, name)["totals"]}
        if name in timings:
            report["median_ms"] = round(statistics.median(timings[name]))
            report["p90_ms"] = round(
                statistics.quantiles(timings[name], n=10, method="inclusive")[8]
            )
            report["failed_reads"] = failures[name]
        print(json.dumps(report, ensure_ascii=False))


if __name__ == "__main__":
    main()
