# ADR-0041: Explicit evaluation-freshness obligation

- Status: Accepted
- Date: 2026-07-16

## Context

The zero-parameter `requireFreshEvaluation` obligation had no independently
measurable semantics and was incorrectly treated as ordinary lifetime binding.

## Decision

Replace it pre-1.0 with `maximumEvaluationAgeSeconds(UInt64)`. Publication
requires a positive value no greater than 3,600 seconds. Issuance receives an
explicit `issuedAt`, compares it with `EvaluationInput.evaluationTime`, and
rejects future evaluation or age beyond the bound with a dedicated reason.

Authorization expiry remains a separate constraint. All time is host supplied;
no ambient or trusted clock is implemented.

This decision explicitly supersedes ADR-0033's requirement that issue time equal
evaluation time. ADR-0033's non-conflicting expiry and validation-boundary rules
remain active.

## Consequences

Callers must supply explicit issuance time and migrate the old obligation. A
trusted-time facility remains a production blocker.
