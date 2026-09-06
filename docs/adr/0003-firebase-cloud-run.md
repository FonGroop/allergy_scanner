# ADR 0003: Firebase identity/data with Cloud Run analysis

Superseded for database/hosting by [ADR 0006](0006-postgresql-on-vps.md). Firebase Auth/App Check remain in use; Firestore and Cloud Run are no longer the deployment path.

Status: accepted.

Firebase Auth provides anonymous accounts and links email, Google, or Apple credentials without changing the UID. Firestore stores user-owned consent/profile data and backend-written scan snapshots. App Check protects the deployed API after a monitoring period.

FastAPI runs on Cloud Run and verifies both tokens. Secret Manager supplies OpenAI and operational credentials. This keeps secrets and authoritative evaluation out of the shipped app while retaining native Firebase identity and realtime data access.
