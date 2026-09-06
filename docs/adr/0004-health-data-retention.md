# ADR 0004: Health-data minimization and retention

Status: accepted pending legal/DPIA approval.

One adult owns one self-or-child profile. The profile stores an optional non-identifying alias, EU-14 IDs, custom avoids, and version metadata; it does not request a full child name or birth date. Consent evidence is immutable.

Structured scan snapshots expire after 365 days and support per-scan deletion, delete-all, export, withdrawal, and account deletion. Photos are never persisted. Analytics and operational logs must exclude aliases, restrictions, raw OCR, and result evidence.
