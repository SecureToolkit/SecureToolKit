# ADR-0004: Policy Evaluation

- **Status:** Accepted for Phase 0
- **Date:** 2026-07-14

## Context

Authorization decisions must be reproducible, testable, explainable, and independent of nondeterministic model judgments or ambient process state.

## Decision

Policy evaluation will be deterministic over a complete immutable, canonical, versioned input. Its outcomes are deny, require confirmation, or allow, with stable reason codes and obligations. Missing, invalid, unknown, unavailable, or indeterminate required policy state fails closed. Semantic model judgments may deny or escalate but never cause allow.

Policy evaluation will not perform network calls or read hidden clock, randomness, locale, mutable globals, or unordered state. Required environmental values are explicit bound inputs.

## Consequences

- Policies and evaluators require versions and cross-platform conformance vectors.
- Dynamic facts must be host-attested inputs with freshness, not fetched implicitly during evaluation.
- Expressiveness will be constrained to preserve bounded deterministic behavior.

## Alternatives considered

- **Model-as-judge authorization:** rejected because it is untrusted and nondeterministic.
- **Implicit default policy:** rejected because missing policy must deny.
- **General-purpose scripting:** not selected because termination, side effects, and determinism are difficult to guarantee.

## Open questions

Policy representation, conflict resolution, obligation vocabulary, resource bounds, migration, and administrative authorization are deferred to Phase 5.
