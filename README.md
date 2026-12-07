# Allergy Scanner

Production-oriented Flutter and FastAPI foundation for checking Polish and English food labels against one adult-owned allergy profile. The app supports barcode scans, server and on-device OCR, manual entry, four evidence-based result states, anonymous Firebase accounts, and 12-month structured history.

The app never calls a product “safe.” A green result means only: no conflicts were detected in available data that was confirmed complete. Missing or unconfirmed evidence is always inconclusive.

## Repository layout

- `lib/domain`: immutable models, EU-14 catalog, parsing, matching, and status policy.
- `lib/data`: API/local repositories, authenticated API client, and native OCR adapter.
- `lib/ui`: Polish/English Material 3 views and MVVM view models.
- `ios/Runner/NativeOcrPlugin.swift`: offline Apple Vision OCR.
- `android/app/src/main/kotlin`: Android OCR bridge using the bundled ML Kit Latin recognizer in every build type (see the [device comparison](docs/multilingual-scanning.md#android-ocr-comparison)).
- `backend`: authenticated FastAPI service, OFF adapter, deterministic evaluator, optional Cloudflare OCR correction, and PostgreSQL storage.
- `backend/deploy`: PostgreSQL, FastAPI, HTTPS, and backups on one Linux VPS.
- `docs`: architecture decisions, privacy boundaries, and release gates.

## Scan labels offline

On Android and iOS, open the server-connected app once with internet access and
finish consent and profile setup. The app saves a copy of the profile on the
phone, then photos and manually entered labels can be analyzed in airplane mode.
Label photos are always read on the phone (Apple Vision on iOS, ML Kit on Android); the crop is never uploaded.
History is one list for the whole account. A result made on the phone is saved
there first and uploaded when the phone is online, so every phone signed in to
the account shows it; an open app checks for changes every 15 seconds and on
return to the foreground. The Profile export downloads the account data held by the server. Barcode lookup and profile edits
need the backend. The optional AI action only sends the reviewed label text
after you confirm, and appears only when the server enables it.

## Run locally without cloud services

Local mode creates an on-device anonymous ID, stores the profile/history locally, and uses the same deterministic evaluator as the backend:

```bash
flutter pub get
flutter run --dart-define=APP_ENV=development
```

Barcode lookup needs the backend. Local OCR/manual entry continues offline.

To build a release APK for a physical Android phone when no backend is running, configure an Android signing key first. [Android signing setup](docs/deployment.md#android)

```bash
flutter build apk --release --dart-define-from-file=config/offline.example.json
"$HOME/Library/Android/sdk/platform-tools/adb" -d install -r build/app/outputs/flutter-apk/app-release.apk
```

Open Allergy Scanner on the phone after installation. This configuration stores
consent, profile, and history on the device and supports ingredient photos and
manual text. Barcode product lookup and cloud account features need a running
backend. Hosted profiles are not copied into this separate local storage. Use
`config/production.android.json` again when the hosted API is available; a release
build does not automatically mean a hosted build.

## Run on an iPhone with the backend on your Mac

Use Python 3.12+, the Flutter SDK required by `pubspec.yaml`, Xcode, and CocoaPods (the cropper currently uses CocoaPods).

Prepare the backend once:

```bash
cd /Users/victorklovak/StudioProjects/allergy_scanner/backend
python3.12 -m venv .venv
.venv/bin/pip install -e '.[dev]'
```

Stop any existing backend with Ctrl-C in its terminal, then run:

```bash
ENVIRONMENT=development \
FIREBASE_PROJECT_ID= \
DATABASE_URL= \
TAXONOMY_BUCKET= \
ALLOW_UNAUTHENTICATED=true \
ENABLE_LLM_FALLBACK=false \
.venv/bin/uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

These command-level settings override an existing `.env` without editing it. Leave `DATABASE_URL` empty for temporary storage, or point it to a local PostgreSQL instance and run `python -m app.migrate` first. This local mode uses temporary backend storage and keeps the profile and scan history on the device. Barcode lookup still requires internet access to Open Food Facts. Use unauthenticated mode only on your trusted development network.

1. Connect the Mac and iPhone to the same Wi-Fi. Find the Mac's current address in **System Settings → Wi-Fi → Details → TCP/IP**. Do not use `127.0.0.1` or `0.0.0.0` as the iPhone's server address.
2. On iPhone Safari, open `http://<MAC_WIFI_IP>:8000/health`. It should return `{"status":"ok","environment":"development"}`. Check this before starting a barcode scan.
3. Connect and trust the iPhone in Xcode, enable **Settings → Privacy & Security → Developer Mode** on the phone, and select your development team under Runner's **Signing & Capabilities** in `ios/Runner.xcworkspace` if signing is not yet configured.
4. Run the app from a second terminal, substituting the device ID and Mac address:

```bash
cd /Users/victorklovak/StudioProjects/allergy_scanner
flutter pub get
flutter devices
flutter run -d <IPHONE_DEVICE_ID> \
  --dart-define=APP_ENV=development \
  --dart-define=API_BASE_URL=http://<MAC_WIFI_IP>:8000
```

Grant camera, photo, and local-network access when requested. Review denied permissions under the app's entry in iPhone Settings and **Privacy & Security → Local Network**.

For a saved configuration, copy `config/local.example.json` to `config/local.json`, replace its API address with the Mac's Wi-Fi address, and use `flutter run -d <IPHONE_DEVICE_ID> --dart-define-from-file=config/local.json`. This example deliberately omits Firebase values. The example's `127.0.0.1` works for the iOS simulator on the Mac; Android emulators use `10.0.2.2`.

### Connection troubleshooting

- **Connection refused:** confirm the backend terminal is running and the command includes `--host 0.0.0.0 --port 8000`. The default Uvicorn localhost binding cannot accept iPhone connections.
- **Health page never opens:** verify the current Mac IP, allow the Python backend through the Mac firewall, and check that guest Wi-Fi/client isolation or a VPN is not separating the devices.
- **Wireless Flutter install/debug cannot attach:** allow Codex or your terminal under **macOS System Settings → Privacy & Security → Local Network**, then retry. A USB connection avoids wireless discovery.
- **Health works but the app fails:** check app local-network permission and the `API_BASE_URL` passed to this build. Stop and rerun Flutter after changing defines; hot reload does not change them.
- **Photo reading fails:** retry with a clear cropped ingredients section or enter the text manually. Hosted builds try the server first and fall back to native OCR.

## Run with Firebase sign-in and the PostgreSQL API

Copy `config/dev.example.json` (or staging/production), replace all public Firebase placeholders and the API base URL, and run:

```bash
flutter run --dart-define-from-file=config/dev.json
```

Use a configured authenticated backend with PostgreSQL (`DATABASE_URL`) and Firebase credentials for sign-in verification. Profiles, consent, scan history, and feedback are accessed through the API; Firestore is not used. Do not reuse the unauthenticated local command for a hosted deployment. The mobile build accepts only public Firebase application configuration and the API base URL. Cloudflare and OFF configuration belong on the server.

## Scan recovery and navigation

Photo selection and cropping remain user-controlled. Before presenting the cropper, an iOS readiness check waits up to 3 seconds for the picker dismissal to finish; a failed handoff returns a recoverable error. OCR has a 30-second deadline, scan analysis has a 20-second overall deadline (including authentication), and HTTP requests have a 15-second deadline. OCR cancellation and timeouts ignore late native responses. iOS decoding runs off the main thread and limits the oriented image to 2,560 pixels per dimension.

Completed results appear immediately while history synchronizes separately with a 5-second deadline. A history warning offers retry without replacing the current result. Home, History, and Profile retain state and crossfade over 180 ms; accessibility navigation uses an 80 ms fade and disabled animations switch immediately.

### Physical-device acceptance checks

- Scan a barcode with the backend running, stop the backend and retry, then restart it and retry again. Expect a localized recoverable error while it is unavailable.
- Use camera and gallery photos, including a large rotated photo. Confirm cropping closes and recognized text appears or a recoverable error appears within 30 seconds of OCR starting.
- Cancel photo selection, cropping, and OCR; deny camera access; retry with a readable photo. Existing text must remain intact on failure.
- Finish online setup, turn on airplane mode, force-close and reopen the app.
  Analyze a label photo, restart again, and open the result under **On this device**.
  Try barcode lookup offline, then restore connectivity and retry.
- Leave during OCR/analysis and switch tabs rapidly. No late navigation, overwritten text, stuck spinner, or lost tab scroll position should occur.

## Verification

```bash
flutter analyze
flutter test
flutter test integration_test/app_test.dart
# Physical iPhone (including wireless):
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/native_ocr_test.dart -d <IPHONE_DEVICE_ID> --publish-port

backend/.venv/bin/ruff check backend
backend/.venv/bin/mypy backend/app backend/scripts
backend/.venv/bin/pytest backend/tests
```

PostgreSQL integration tests run when `TEST_DATABASE_URL` points to a dedicated database ending in `_test`; CI provisions PostgreSQL 17 automatically.

## Deployment boundary

For Linux VPS hosting with PostgreSQL, Docker, and HTTPS, plus Android/iOS build commands, follow [Server deployment and mobile builds](docs/deployment.md). See [the database migration review](docs/project-review.md) for findings, validation, and remaining release work.

Code and deployable configuration are included, but a real VPS, Firebase sign-in configuration, Apple/Google identity credentials, server secrets, App Check enforcement, store signing, physical-device OCR validation, and legal/medical review require the owner’s cloud accounts, certificates, hardware, and approvals. See [release checklist](docs/release-checklist.md).
