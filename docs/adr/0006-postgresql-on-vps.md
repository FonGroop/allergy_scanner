# ADR 0006: PostgreSQL beside the API on the VPS

Status: accepted, 2026-09-06. Replaces ADR 0003's database and hosting decision.

Keep Firebase Authentication and App Check. Store profiles, consent, scans, and feedback in PostgreSQL 17 alongside FastAPI on the Linux VPS. A fresh database is acceptable; no Firestore import is requested.

The app no longer imports Firestore. Profile and history repositories use authenticated API routes. The API determines ownership from the verified Firebase UID and exposes no endpoint for client-authored scan results. Offline development still uses on-device storage; hosted mode requires network connectivity and does not silently fall back to local persistence.

PostgreSQL has a persistent Docker volume and no published port. An application role owns only its schema and is not a superuser. Versioned, checksummed SQL migrations run before the API starts. Startup fails outside development/test when DATABASE_URL is missing. Health includes a database query.

Consent is immutable per user/version. Reads hide expired scans immediately; cleanup runs at startup/hourly and cascades to feedback. Account deletion is transactional for database rows; Firebase identity deletion follows it and can be retried if the external service fails. Export uses one consistent database snapshot. Bulk deletion is not limited to the history display page.

A single server is a single failure domain: encrypted off-server backups and tested restore procedures are required. Rate limiting/idempotency remain per-process and need separate shared storage before horizontal scaling. This decision does not remove Firebase sign-in or promise full feature support on every registered Flutter platform.
