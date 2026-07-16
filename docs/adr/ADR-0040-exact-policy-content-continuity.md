# ADR-0040: Exact policy-content continuity

- Status: Accepted
- Date: 2026-07-16

## Context

Re-evaluation detected policy substitutions only when they changed the observed
decision. Added or changed unmatched content under the same IDs could pass.

## Decision

`PolicyDecisionBinding` retains the complete exact `PolicySnapshot` and the
complete selected `PolicyDefinition` when present, as well as requested
identities. Issuance and validation require exact structural equality and then
re-evaluate as defense in depth.

Snapshot equality includes all policy content, lifecycle, rules, constraints,
obligations, publishing authority, and private host-domain identity. No hashing,
serialization, or identity-only shortcut is introduced.

## Consequences

Observationally equivalent same-ID substitutions reject. Decisions are larger;
aggregate snapshot limits bound worst-case retained structure.

