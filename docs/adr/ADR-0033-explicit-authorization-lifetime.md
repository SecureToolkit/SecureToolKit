# ADR-0033: Explicit Authorization Lifetime

- Status: Superseded in part by ADR-0041
- Date: 2026-07-15

## Context

Ambient clock reads would make security decisions nondeterministic and would
silently imply a trusted-time facility that does not exist.

## Decision

Issue time equals the bound evaluation input's explicit evaluation time. The host
supplies expiry and a requested maximum duration. Duration is capped at 3,600
seconds and by every applicable input expiry. Validation receives explicit time;
issue is inclusive and expiry is exclusive.

## Consequences

Tests are deterministic and no system clock exists in the core. The host must
eventually supply trustworthy time. Phase 6 represents time but does not attest
or secure it.

## Supersession

ADR-0041 replaces the requirement that issue time equal evaluation time. Current
issuance receives an explicit host-supplied `issuedAt` that may be later than
evaluation time. `maximumEvaluationAgeSeconds` provides the positive bounded
freshness constraint. The finite-duration ceiling, bound-input expiry, explicit
validation time, inclusive issue boundary, and exclusive expiry boundary remain
active.
