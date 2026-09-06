# Architecture

The mobile client is split into Flutter views, view models, domain use cases, repository contracts, data adapters, and native OCR services. Widgets never receive backend DTOs and contain no evaluation policy. `AppDependencies` is the composition root.

```text
Flutter view -> ViewModel -> ScanRepository -> FastAPI -> OFF/parser/taxonomy
                         \-> local deterministic evaluator (offline/manual dev mode)
Native camera -> Apple Vision / ML Kit -> editable text review -> repository
Firebase Auth/App Check -------------------------------> protected API
PostgreSQL on the VPS <------------------------------- API-owned persistence
```

The backend, not the mobile binary, owns OFF access policy, OpenAI credentials, parsing fallback, taxonomy versions, deterministic matching, scan persistence, and account export/deletion. Label images stay on the device and are deleted after OCR or cancellation.

## Stable contracts

The public domain contract is defined independently in Dart and Pydantic and uses camel-case JSON. Result precedence is `danger`, `caution`, `noConflictDetected`, then `inconclusive`; completeness can authorize green but can never suppress positive red/amber evidence.

The server accepts Firebase ID and App Check tokens, request/locale/idempotency headers, and profile IDs. It loads the health profile server-side, so restriction lists, aliases, history, and photos are not sent to OpenAI or included in operational logs.

## Data ownership

The client uses authenticated API routes for profiles, consent, history, deletion, and export. Every database operation scopes ownership to the UID verified from Firebase, never a UID supplied in JSON. PostgreSQL stores versioned consent records, profiles, scan snapshots, and feedback. Only scan analysis endpoints can create results. Consent is immutable per user/version. History excludes expired records; an hourly cleanup deletes them and their feedback. Bulk deletion and export include every record, while the history display is capped at 200. The API and database run in the same VPS Compose stack; PostgreSQL has no public port. See ADR 0006 and the deployment guide.

See the numbered decisions in `docs/adr` for the non-negotiable policy choices.
