# allergy_scanner

Flutter allergy scanning app with barcode-first product lookup and ingredient-label fallback.

## What was added

- Barcode scanning flow for EAN-13 / UPC products using `mobile_scanner`
- Open Food Facts barcode lookup with graceful fallback when a product is not found
- Ingredient scanner flow with camera/gallery capture guidance, crop-before-OCR, and manual ingredient entry fallback
- OCR request wiring that can send the selected image path plus base64 payload to an OCR backend
- LLM ingredient structuring that returns `main_ingredients` and `trace_ingredients`, with an OpenAI-compatible option and a local fallback parser

## Runtime configuration

Configure OCR and LLM backends through Dart defines:

```bash
flutter run \
  --dart-define=PADDLE_OCR_ENDPOINT=https://your-ocr-endpoint/layout-parsing \
  --dart-define=PADDLE_OCR_API_KEY=your-paddle-token \
  --dart-define=LLM_API_URL=https://api.openai.com/v1/chat/completions \
  --dart-define=LLM_API_KEY=your-openai-key \
  --dart-define=LLM_MODEL=gpt-4.1
```

## Notes

- Barcode lookup uses the Open Food Facts product API.
- OCR uses Paddle layout-parsing API payload parsing (`layoutParsingResults`, `ocrResults`, markdown cleanup).
- LLM extraction uses strict JSON schema output with `main_ingredients` and `trace_ingredients`.
- `OPENAI_API_KEY` is also accepted as a fallback if `LLM_API_KEY` is not provided.
- If OCR text quality is poor, the app prompts the user to retake the photo or use manual ingredient entry.
