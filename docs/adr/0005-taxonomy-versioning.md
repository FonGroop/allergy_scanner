# ADR 0005: Versioned taxonomy snapshots

Status: accepted.

The backend refreshes the Open Food Facts ingredient taxonomy daily, validates its shape, records a SHA-256 digest, uploads an immutable snapshot, and updates a small active pointer only after validation. The previous snapshot remains available for rollback.

Cloud Run instances load the active snapshot in memory. Results persist the taxonomy and rule-set versions. Curated EU rules and explicit exemptions run after normalization; taxonomy ancestry alone never establishes a regulated allergen.
