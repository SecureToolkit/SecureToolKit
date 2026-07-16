# ADR-0029: PolicyDecision binding, reasons, and obligations

- **Status:** Accepted
- **Date:** 2026-07-15

## Decision

Only `PolicyEvaluator` constructs a decision. It binds an explicit caller ID,
exact snapshot/policy versions, complete `EvaluationInput`, closed outcome,
ordered stable reasons, matches, constrained scope, obligations, and decision
version. Obligations are inert declarations. Allow is explicitly not authorization.

## Consequences

Ordinary callers cannot fabricate evaluated evidence through a public initializer.
Authenticity, trusted time, confirmation, issuance, consumption, and execution are
not implied and remain later-phase responsibilities.

## RC0.2 supersession

ADR-0040 requires complete exact snapshot and selected-policy content in the
decision binding. ADR-0041 replaces zero-parameter freshness with a positive
bounded maximum evaluation age.
