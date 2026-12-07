# Architecture

The mobile client is split into Flutter views, view models, domain use cases, repository contracts, data adapters, and native OCR services. Widgets never receive backend DTOs and contain no evaluation policy. `AppDependencies` is the composition root.

```text
Barcode -> ScanRepository -> FastAPI -> OFF/parser/taxonomy
Label crop -> authenticated server OCR (native OCR on failure or offline) -> text cleanup -> editable review -> local evaluator
                       explicit AI check -> FastAPI -> bounded Cloudflare suggestions
Firebase Auth/App Check -------------------------------> protected API
PostgreSQL on the VPS <------------------------------- API-owned persistence
```

The backend owns OFF access policy, Cloudflare credentials, optional OCR correction, taxonomy versions, deterministic matching, scan persistence, and account export/deletion. The OCR route processes the selected crop in memory. Temporary device images are deleted after recognition or cancellation.

## Stable contracts

The public domain contract is defined independently in Dart and Pydantic and uses camel-case JSON. Result precedence is `danger`, `caution`, `noConflictDetected`, then `inconclusive`; completeness can authorize green but can never suppress positive red/amber evidence.

The server accepts Firebase ID and App Check tokens, request/locale/idempotency headers, and profile IDs. It loads the health profile server-side. The optional Cloudflare request contains only selected OCR words and candidates from the public vocabulary.

## Data ownership

The client uses authenticated API routes for cloud profiles, consent, history, deletion, and export. Every database operation scopes ownership to the UID verified from Firebase. PostgreSQL stores versioned consent records, profiles, scan snapshots, and feedback. The scan analysis endpoints create server results; `POST /v1/scans/device` stores results a phone evaluated itself, marked with `origin: device`, which is never shown to the user and cannot replace a server result. Consent is immutable per user/version. Cloud history excludes expired records, and an hourly cleanup deletes them and their feedback. Bulk deletion and export include every cloud record, while the cloud history display is capped at 200.

On Android and iOS, the app can start using a verified copy of the current profile
and consent after initial online setup. The encrypted device store is scoped by
backend and Firebase UID, with its key in Android Keystore-backed storage or
Apple Keychain. It holds the setup copy, the phone's own results, an outbox of
uploads and deletions the server has not confirmed, and the last server history
for offline use. `HistorySync` sends the outbox and fetches the history with an
ETag, so an unchanged history costs a 304 and no scans; the app does this every
15 seconds while open, on resume, on pull-to-refresh and after each change. A
phone's uploaded result that disappears from the server was deleted on another
device and is removed locally. An AI correction updates the device result and
uploads it again. See ADR 0006 and the deployment guide.

See the numbered decisions in `docs/adr` for the non-negotiable policy choices.
