# ADR 0006: PostgreSQL beside the API on the VPS

Status: accepted, 2026-09-06. Replaces ADR 0003's database and hosting decision.

Keep Firebase Authentication and App Check. Store profiles, consent, scans, and feedback in PostgreSQL 17 alongside FastAPI on the Linux VPS. A fresh database is acceptable; no Firestore import is requested.

The app no longer imports Firestore. Cloud profile and history repositories use authenticated API routes. The API determines ownership from the verified Firebase UID. On Android and iOS, the hosted app saves an encrypted copy of verified setup data and runs label analysis locally after first setup. Since 2026-12-07 device label results are uploaded to the account (structured snapshots only, never the photo or raw OCR text), so the account's other phones and a reinstall see them; the server marks them `origin: device` and never lets them replace a server-evaluated result. Barcode lookup and cloud data operations require connectivity.

PostgreSQL has a persistent Docker volume and no published port. An application role owns only its schema and is not a superuser. Versioned, checksummed SQL migrations run before the API starts. Startup fails outside development/test when DATABASE_URL is missing. Health includes a database query.

Consent is immutable per user/version. Reads hide expired scans immediately; cleanup runs at startup/hourly and cascades to feedback. Account deletion is transactional for database rows; Firebase identity deletion follows it and can be retried if the external service fails. Export uses one consistent database snapshot. Bulk deletion is not limited to the history display page.

A single server is a single failure domain: encrypted off-server backups and tested restore procedures are required. Rate limiting/idempotency remain per-process and need separate shared storage before horizontal scaling. This decision does not remove Firebase sign-in or promise full feature support on every registered Flutter platform.
