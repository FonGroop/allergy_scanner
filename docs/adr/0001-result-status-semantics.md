# ADR 0001: Evidence-based result status

Status: accepted.

The product uses four results: danger for a confirmed primary-ingredient match; caution for trace, ambiguous, or unresolved fuzzy evidence; no-conflict-detected only for complete evidence with no match; and inconclusive for incomplete or unavailable evidence.

Positive evidence wins even when the label is incomplete. Negative evidence becomes green only after OFF completeness checks or explicit user confirmation that both the full ingredients section and every trace statement are present. UI copy never says “safe.” This policy is deterministic and versioned with every result.
