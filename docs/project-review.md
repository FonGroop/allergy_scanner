# Project review: server database migration

Scope: app/backend data flow, ownership, persistence, deletion/export, and VPS deployment. This is not a full visual audit or exhaustive security assessment.

## Findings addressed

| Finding | Change |
| --- | --- |
| Flutter directly read/wrote Firestore profiles, consent, and history, bypassing the VPS API. | Replaced these adapters with authenticated API repositories and removed the Flutter Firestore dependency. |
| The backend chose storage based on Firebase project configuration; without it, data was only in memory. | PostgreSQL is selected by DATABASE_URL. Hosted environments refuse to start without it. Firebase is used independently for identity verification. |
| Profile and consent write endpoints and history read/bulk-delete endpoints did not exist. | Added these contracts with verified-user ownership, validated primary profiles, immutable consent versions, and server-owned scan writes. |
| History bulk deletion removed only the first 400 Firestore documents. | The API deletes all of the user's scans in one database transaction; the 200-result display cap does not limit deletion/export. |
| Account deletion omitted feedback outside the user's Firestore subcollections. | PostgreSQL foreign keys cascade scan/account deletion to feedback. Export includes owned feedback. |
| Expiry relied on a Firebase TTL service. | Unexpired filtering in reads/export plus startup/hourly PostgreSQL cleanup. |
| Health reported success without checking the database. | Health performs a database query; startup verifies the migration version. |
| Server setup had no local database volume, schema initialization, or backup workflow. | Added PostgreSQL 17, a non-superuser application role, migrations, a persistent volume, and a backup/restore procedure. |

## Validation

The backend tests cover real PostgreSQL persistence across connections, repeatable migrations, user isolation (including matching IDs across users), consent immutability, expiry/feedback cleanup, export/delete beyond a display page, and the complete API profile-to-scan/history flow. Flutter repository tests check authenticated requests, serialization, history operations, failures, and delayed-authentication timeouts. Existing scan/UI regression tests remain part of verification.

Results: 57 Flutter tests and 26 backend tests passed, along with Flutter analysis, Ruff, and MyPy. The server initialization script and restricted role were exercised locally. Data survived a PostgreSQL server restart, and a custom-format backup restored successfully into a separate test database. The deployable wheel includes the SQL migrations. Full Docker/Caddy/TLS execution needs the VPS or Docker-enabled CI; Docker is not installed on this Mac.

## Remaining release work

- Configure the actual VPS, DNS, Firebase Auth/App Check credentials, database passwords, and mobile API URL; no live deployment has been performed.
- The user requested a fresh database. Previously deployed apps that access Firestore need an update; no automatic import or cloud deletion occurs.
- Firebase-generated options exist, but this app still enables Firebase through its compile-time environment configuration. Use the per-platform JSON settings in the deployment guide.
- Android still uses a debug release signing key and an example application ID. Apple signing/App Check capabilities need configuration before distributing a release.
- Registered platforms do not imply full scanner support: native OCR implementations target Android/iOS, and Firebase App Check/Crashlytics support must be reviewed before desktop/web releases.
- Hosted mode now needs the API for loading/updating profile and history. It has no new offline synchronization queue; explicit local development mode remains available.
- API rate limits and idempotency are still in process memory; keep one instance until shared controls are implemented. Database deletion and Firebase identity deletion span two systems, so operational retries must remain available.
- The optional taxonomy refresh script remains separate from the runtime evaluator. This migration does not add taxonomy ingestion or change allergen analysis policy.
- Backups contain sensitive app data. Protect, rotate, copy off-server, and verify restore procedures; volume persistence alone is insufficient.
