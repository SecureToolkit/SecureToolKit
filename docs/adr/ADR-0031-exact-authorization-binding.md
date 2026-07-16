# ADR-0031: Exact Authorization Binding

- Status: Accepted
- Date: 2026-07-15

## Context

Binding only identifiers would permit substitution when mutable or differently
published content reuses related names.

## Decision

An authorization retains exact values for one `PolicyDecision`,
`EvaluationInput`, `CanonicalRequest`, `ToolDefinition`, registry snapshot, and
policy snapshot, plus exact subject, tenant, session, and delegation facts.
Phase 6 re-evaluates the supplied snapshot and requires exact decision equality,
preventing same-ID/different-content policy substitution. Validation compares
exact value equality. There is no latest-version lookup or partial matching.

## Consequences

Any bound mutation invalidates validation. Artifacts may be larger than an
identifier-only envelope, but Phase 6 remains deterministic and makes no hashing
or cryptographic commitment claim.

## RC0.1 amendment

Exact binding includes the complete schema, Phase 3 tool-definition reference,
argument-derived resource set, and authenticated host authority. Validation also
requires the external host-retained capability boundary rather than trusting a
value recovered from the artifact.

ADR-0037, ADR-0039, and ADR-0040 extend exact binding to proposal assessment,
complete future consumption identity, and observationally unchanged policy
content. Validation also independently expects `AuthorizationID`.
