# allergy_scanner

Flutter allergy scanning app with barcode-first product lookup and ingredient-label fallback.

## What was added

- Barcode scanning flow for EAN-13 / UPC products using `mobile_scanner`
- Open Food Facts barcode lookup with graceful fallback when a product is not found
- Ingredient scanner flow with camera/gallery capture guidance, crop-before-OCR, and manual ingredient entry fallback
- OCR request wiring that can send the selected image path plus base64 payload to an OCR backend
- LLM ingredient structuring that returns `main_ingredients` and `trace_ingredients`, with an OpenAI-compatible option and a local fallback parser

## Runtime configuration

The app can run with demo fallbacks, or with real backends configured through Dart defines:

```bash
flutter run \
  --dart-define=PADDLE_OCR_ENDPOINT=https://your-ocr-endpoint \
  --dart-define=LLM_EXTRACTION_ENDPOINT=https://your-llm-endpoint \
  --dart-define=OPENAI_API_KEY=your-key \
  --dart-define=LLM_MODEL=gpt-4.1
```

## Notes

- Barcode lookup uses the Open Food Facts product API.
- OCR/LLM integration is adapted into the app service layer so barcode and ingredient scans both end in the same result flow.
- If OCR text quality is poor, the app prompts the user to retake the photo or use manual ingredient entry.
