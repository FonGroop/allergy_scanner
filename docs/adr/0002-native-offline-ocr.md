# ADR 0002: Native offline OCR

Status: accepted.

iOS uses Apple Vision in accurate mode with Polish/English hints, language correction, and curated allergen words. Android uses the bundled ML Kit Latin recognizer so recognition is available before any model download. The Flutter service receives ordered lines, full text, language hints, nullable confidence, and engine identity.

OCR never produces a safety result. Every output is editable, and green additionally requires the user’s complete-label confirmation. Temporary images are deleted after recognition, retake, or abandonment and are never uploaded.
