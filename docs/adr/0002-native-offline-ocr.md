# ADR 0002: Hosted and offline OCR

Status: accepted.

iOS uses Apple Vision in accurate mode with Polish/English hints, language correction, and curated allergen words. Android uses the bundled ML Kit Latin text recognizer in every build type, with blocks ordered top to bottom. PaddleOCR was evaluated on the same package photos and removed (see the Android OCR comparison in `docs/multilingual-scanning.md`). The Flutter service receives ordered lines, full text, detected languages when provided by the engine, nullable confidence, and engine identity.

Both platforms read the user-selected crop on the device, online and offline. The server's Tesseract endpoint was the first reader for hosted phones until 2026-11-29, when it placed 108 of 169 allergen findings on the round-3 public photos versus 166 for ML Kit. The endpoint remains in the API for older builds.

OCR never produces a safety result. Every output is editable, and green additionally requires the user’s complete-label confirmation. Temporary images are deleted after recognition, retake, or abandonment.
