import io
import subprocess
from datetime import UTC, datetime
from pathlib import Path

import pytest
from PIL import Image, ImageDraw, ImageFont

from app.label_ocr import MAX_IMAGE_BYTES, InvalidLabelImage, recognize_label
from app.models import ConsentRecord
from tests.test_api import configured_client, post_headers


def label_png() -> bytes:
    image = Image.new("RGB", (740, 110), "white")
    draw = ImageDraw.Draw(image)
    draw.multiline_text(
        (15, 8),
        "Ingredients: milk, sugar, salt.\nMay contain peanuts.",
        font=ImageFont.load_default(size=30),
        fill="black",
    )
    output = io.BytesIO()
    image.save(output, "PNG")
    return output.getvalue()


def test_crop_route_requires_consent_and_retains_no_scan(monkeypatch: pytest.MonkeyPatch) -> None:
    client, storage = configured_client()
    headers = {**post_headers(), "Content-Type": "image/png"}
    data = label_png()
    assert client.post("/v1/ocr", headers=headers, content=data).status_code == 403
    storage.consents["user-1", "2026-08"] = ConsentRecord(
        version="2026-08",
        accepted_at=datetime.now(UTC),
        adult_confirmed=True,
        health_data_consent=True,
    )

    def fake_reader(crop: bytes, *, psm: int) -> str:
        assert psm == 6
        assert crop == data
        return "Ingredients: milk"

    monkeypatch.setattr("app.main.recognize_label", fake_reader)
    response = client.post("/v1/ocr", headers=headers, content=data)
    assert response.status_code == 200
    assert response.json()["fullText"] == "Ingredients: milk"
    assert not storage.scans
    assert (
        client.post(
            "/v1/ocr", headers={**headers, "content-length": str(MAX_IMAGE_BYTES + 1)}, content=data
        ).status_code
        == 413
    )
    assert client.post("/v1/ocr", headers=post_headers(), json={}).status_code == 415


def test_invalid_image_never_reaches_engine() -> None:
    with pytest.raises(InvalidLabelImage):
        recognize_label(b"not an image")


@pytest.mark.skipif(not Path("/usr/bin/tesseract").exists(), reason="Tesseract CLI required")
def test_bundled_engine_reads_ingredients() -> None:
    langs = subprocess.check_output(["/usr/bin/tesseract", "--list-langs"], text=True)  # noqa: S603
    if "pol" not in langs.splitlines():
        pytest.skip("Polish weights required")
    text = recognize_label(label_png()).lower()
    assert "milk" in text and "peanuts" in text
