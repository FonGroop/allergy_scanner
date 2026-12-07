# Privacy and security boundaries

- Treat profile restrictions and scan evidence as health data. Production activation requires an approved GDPR legal basis, explicit-consent wording, DPIA, child/guardian review, retention policy, and processor records.
- Public Firebase app identifiers may be compiled into the app. Cloudflare tokens and other server secrets belong in protected server configuration or a secret manager.
- Firebase ID tokens establish user ownership. App Check starts in monitoring mode and is enforced only after real-device validation for Apple App Attest/DeviceCheck and Play Integrity.
- PostgreSQL queries scope every operation to the authenticated UID. The API owns server-evaluated scan writes and preserves the first consent record per version. Results a phone evaluated are uploaded as structured snapshots to the user's own history, marked as device results and unable to overwrite server results. The app reads label crops on the device and does not upload them or the raw OCR text. The API's OCR endpoint, kept for older builds, accepts only the selected crop after authentication and the existing consent check, processes it in memory, and returns text without writing an image or a history record.
- API payloads are bounded, protected calls require request/locale headers, scans require expiring idempotency keys, and the service applies a per-user sliding-window limit. Production ingress should add a distributed device/edge limit, deadlines, replay telemetry, budgets, and alerts.
- Never log request bodies, aliases, restriction arrays, OCR text, evidence strings, tokens, or feedback that can reconstruct health data. Use request IDs, reason codes, timings, rule versions, and coarse status metrics only.
- Account deletion removes profiles, consent, scans, and associated feedback in a PostgreSQL transaction before deleting the Firebase Auth identity. Backups require their own retention/erasure process. Export is generated only for the authenticated UID.
- Open Food Facts attribution and ODbL obligations, plus separate image licensing, must be reviewed before store submission.

Incident response must support disabling LLM fallback, rolling back the active taxonomy/rule version, revoking secrets, disabling affected authentication providers, and communicating deletion/export delays.
