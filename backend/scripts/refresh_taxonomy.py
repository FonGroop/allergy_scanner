import hashlib
import json
import os
from datetime import UTC, datetime

import httpx
from google.cloud.storage import Client  # type: ignore[import-untyped]

SOURCE_URL = "https://static.openfoodfacts.org/data/taxonomies/ingredients.json"


def main() -> None:
    bucket_name = os.environ["TAXONOMY_BUCKET"]
    response = httpx.get(SOURCE_URL, timeout=120, follow_redirects=True)
    response.raise_for_status()
    payload = response.content
    taxonomy = json.loads(payload)
    if not isinstance(taxonomy, dict) or len(taxonomy) < 1_000:
        raise ValueError("Open Food Facts ingredient taxonomy failed validation")
    digest = hashlib.sha256(payload).hexdigest()
    stamp = datetime.now(UTC).strftime("%Y%m%dT%H%M%SZ")
    client = Client()
    bucket = client.bucket(bucket_name)
    versioned_name = f"taxonomies/ingredients-{stamp}-{digest[:12]}.json"
    bucket.blob(versioned_name).upload_from_string(payload, content_type="application/json")
    pointer = json.dumps({"object": versioned_name, "sha256": digest, "updatedAt": stamp})
    bucket.blob("taxonomies/ingredients-current.json").upload_from_string(
        pointer,
        content_type="application/json",
    )


if __name__ == "__main__":
    main()
