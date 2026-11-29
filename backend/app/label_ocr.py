"""Read a single cropped label in memory using the image's bundled Tesseract models."""

import io
import os
import shutil
import subprocess
from typing import Literal

from PIL import Image, ImageOps, UnidentifiedImageError

MAX_IMAGE_BYTES = 16 * 1024 * 1024
MAX_PIXELS = 4096 * 4096
LAYOUT_MODES: dict[str, Literal[3, 6, 11]] = {"auto": 3, "block": 6, "sparse": 11}


class InvalidLabelImage(Exception):
    pass


class OcrUnavailable(Exception):
    pass


def recognize_label(data: bytes | bytearray, *, psm: Literal[3, 6, 11] = 6) -> str:
    try:
        with Image.open(io.BytesIO(data), formats=("JPEG", "PNG")) as image:
            if image.width * image.height > MAX_PIXELS or getattr(image, "n_frames", 1) != 1:
                raise InvalidLabelImage
            # Decode only after checking dimensions. Strip metadata before inference.
            image.thumbnail((2560, 2560), Image.Resampling.LANCZOS)
            gray = ImageOps.exif_transpose(image).convert("L")
            pixels = io.BytesIO()
            gray.save(pixels, format="PPM")
    except (UnidentifiedImageError, OSError, ValueError, Image.DecompressionBombError) as exc:
        raise InvalidLabelImage from exc

    executable = shutil.which("tesseract")
    if not executable:
        raise OcrUnavailable
    try:
        result = subprocess.run(  # noqa: S603 -- fixed executable and bounded layout choices
            [
                executable,
                "stdin",
                "stdout",
                "-l",
                "pol+eng",
                "--oem",
                "1",
                "--psm",
                str(psm),
                "--dpi",
                "300",
            ],
            input=pixels.getvalue(),
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            env={**os.environ, "OMP_THREAD_LIMIT": "1"},
            timeout=7,
            check=True,
        )
    except (OSError, subprocess.SubprocessError) as exc:
        raise OcrUnavailable from exc
    text = result.stdout.decode("utf-8").strip()
    if len(text) > 32_000 or not any(char.isalpha() for char in text):
        raise InvalidLabelImage
    return text
