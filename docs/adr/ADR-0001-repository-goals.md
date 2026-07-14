# ADR-0001: Repository Goals

- **Status:** Accepted for Phase 0
- **Date:** 2026-07-14

## Context

Applications need a dependable boundary between untrusted LLM tool proposals and side effects. Combining model orchestration, execution, and authorization obscures authority and expands the trusted computing base.

## Decision

SecureToolKit will be a Swift 6, Swift Package Manager library for deterministic validation, policy evaluation, confirmation binding, authorization, idempotency contracts, and audit event production. The core will remain platform-neutral where possible. Phase 0 is documentation only and declares no products, targets, dependencies, or runtime behavior.

## Consequences

- The repository optimizes for security clarity and integration contracts rather than agent convenience.
- Features enter one approved phase at a time.
- Public APIs require documentation/examples and applicable invariants require negative tests.
- Apple-specific capabilities require separate adapters.

## Alternatives considered

- **Build an agent SDK:** rejected because planning/model orchestration are outside the security objective.
- **Ship an executor with authorization:** rejected because it collapses the critical trust boundary.
- **Prototype first and document later:** rejected because authorization semantics and threat boundaries must constrain implementation.

## Open questions

License, supported platform matrix, module layout, and release governance must be decided before or during Phase 1 as listed in the roadmap.
