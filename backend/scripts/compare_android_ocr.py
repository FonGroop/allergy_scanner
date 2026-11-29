"""Run the app's Android recognizer on the public package photos and compare scores."""

import argparse
import json
import os
import shutil
import statistics
import subprocess
import tempfile
from pathlib import Path

from scripts.benchmark_public_labels import score


def main() -> None:
    root = Path(__file__).resolve().parents[2]
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--device", required=True, help="Connected Android device ID")
    args = parser.parse_args()
    flutter = shutil.which("flutter")
    if flutter is None:
        parser.error("Flutter is required to build and run the benchmark")
    corpus = root / "backend/benchmarks/public_labels_round3/corpus.json"
    cases = json.loads(corpus.read_text())
    photos = [
        {"id": row["id"], "url": row["dataset_url"], "sha256": row["sha256"]} for row in cases
    ]
    engine = "mlkit"
    expected = "ML Kit"
    with tempfile.TemporaryDirectory() as temp:
        manifest = Path(temp) / "benchmark.json"
        manifest.write_text(
            json.dumps({"OCR_CASES": json.dumps(photos), "EXPECTED_ENGINE": expected})
        )
        subprocess.run(  # noqa: S603 -- fixed argument vector, no shell
            [
                flutter,
                "drive",
                "--profile",
                "-d",
                args.device,
                "--driver=test_driver/integration_test.dart",
                "--target=integration_test/android_ocr_benchmark.dart",
                f"--dart-define-from-file={manifest}",
            ],
            cwd=root,
            env={**os.environ, "FLUTTER_TEST_OUTPUTS_DIR": temp},
            check=True,
        )
        readings = json.loads((Path(temp) / "integration_response_data.json").read_text())[
            "readings"
        ]
    for row in cases:
        reading = readings[row["id"]]
        row["ocr"][engine] = reading["raw"]
        row["ocr"][f"{engine}_reviewed"] = reading["reviewed"]
    elapsed = [readings[row["id"]]["ms"] for row in cases]
    print(
        json.dumps(
            {
                "first_scan_ms": elapsed[0],
                "subsequent_scan_median_ms": statistics.median(elapsed[1:]),
                "subsequent_scan_p90_ms": statistics.quantiles(
                    elapsed[1:], n=10, method="inclusive"
                )[8],
                "scores": [
                    score(cases, name)
                    for name in ["ml_kit_lossless4096", engine, f"{engine}_reviewed"]
                ],
            },
            ensure_ascii=False,
            indent=2,
        )
    )


if __name__ == "__main__":
    main()
