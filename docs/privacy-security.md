# Privacy and security boundaries

- Treat profile restrictions and scan evidence as health data. Production activation requires an approved GDPR legal basis, explicit-consent wording, DPIA, child/guardian review, retention policy, and processor records.
- Mobile code contains no OpenAI or private service keys. Public Firebase app identifiers may be compiled into the app; server secrets belong in protected server configuration or a secret manager.
- Firebase ID tokens establish user ownership. App Check starts in monitoring mode and is enforced only after real-device validation for Apple App Attest/DeviceCheck and Play Integrity.
- PostgreSQL queries scope every operation to the authenticated UID. The API owns scan writes and preserves the first consent record per version. Photos remain local-only; no cloud database or photo bucket is used.
- API payloads are bounded, protected calls require request/locale headers, scans require expiring idempotency keys, and the service applies a per-user sliding-window limit. Production ingress should add a distributed device/edge limit, deadlines, replay telemetry, budgets, and alerts.
- Never log request bodies, aliases, restriction arrays, OCR text, evidence strings, tokens, or feedback that can reconstruct health data. Use request IDs, reason codes, timings, rule versions, and coarse status metrics only.
- Account deletion removes profiles, consent, scans, and associated feedback in a PostgreSQL transaction before deleting the Firebase Auth identity. Backups require their own retention/erasure process. Export is generated only for the authenticated UID.
- Open Food Facts attribution and ODbL obligations, plus separate image licensing, must be reviewed before store submission.

Incident response must support disabling LLM fallback, rolling back the active taxonomy/rule version, revoking secrets, disabling affected authentication providers, and communicating deletion/export delays.
