# Architecture

The mobile client is split into Flutter views, view models, domain use cases, repository contracts, data adapters, and native OCR services. Widgets never receive backend DTOs and contain no evaluation policy. `AppDependencies` is the composition root.

```text
Flutter view -> ViewModel -> ScanRepository -> FastAPI -> OFF/parser/taxonomy
                         \-> local deterministic evaluator (offline/manual dev mode)
Native camera -> Apple Vision / ML Kit -> editable text review -> repository
Firebase Auth/App Check -------------------------------> protected API
Firestore <-------------------------------------------- structured snapshots
```

The backend, not the mobile binary, owns OFF access policy, OpenAI credentials, parsing fallback, taxonomy versions, deterministic matching, scan persistence, and account export/deletion. Label images stay on the device and are deleted after OCR or cancellation.

## Stable contracts

The public domain contract is defined independently in Dart and Pydantic and uses camel-case JSON. Result precedence is `danger`, `caution`, `noConflictDetected`, then `inconclusive`; completeness can authorize green but can never suppress positive red/amber evidence.

The server accepts Firebase ID and App Check tokens, request/locale/idempotency headers, and profile IDs. It loads the health profile server-side, so restriction lists, aliases, history, and photos are not sent to OpenAI or included in operational logs.

## Data ownership

Client access is restricted to `users/{uid}` and its own profile, consent, and scan subcollections. Clients can read/delete scan snapshots but cannot create or modify them. Product cache, feedback, taxonomy pointers, and server logs are server-only. Firestore TTL removes scan snapshots at `expiresAt` after 365 days.

See the numbered decisions in `docs/adr` for the non-negotiable policy choices.
