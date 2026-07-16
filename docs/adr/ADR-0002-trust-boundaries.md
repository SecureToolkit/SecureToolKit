# ADR-0002: Trust Boundaries

- **Status:** Accepted for Phase 0
- **Date:** 2026-07-14

## Context

Model output, retrieved content, and tool output can be attacker-controlled. Host identity, confirmation, storage, and execution have platform-specific authority that should not be implicitly available to the core.

## Decision

Model proposals and semantic judgments are untrusted. SecureToolKit's core boundary covers strict validation, canonicalization, deterministic policy, authorization construction, idempotency contracts, and audit event production. Authenticated context, trusted facilities, confirmation presentation, persistence/anchoring, and execution are host responsibilities connected through narrow adapters. Execution remains outside SecureToolKit under all phases.

Missing provenance is untrusted. Missing policy denies. An adapter is trusted only for its declared role and receives least authority.

## Consequences

- Core APIs cannot accept executable tools or generic side-effect callbacks.
- The host must independently verify and atomically consume authorization before execution.
- A compromised host or dishonest adapter is outside the core guarantee.
- Platform-neutral contracts can be tested independently of Apple frameworks.

## Alternatives considered

- **Trust structured model output:** rejected; structure is not authentication or authority.
- **Embed execution for convenience:** rejected; it would allow authorization bugs to directly perform effects.
- **Treat all host adapters as equally trusted:** rejected; role-specific authority limits compromise.

## Open questions

The exact verifier/consumer boundary, portable artifact option, and host conformance mechanism are deferred to Phase 6.

## RC0.1 amendment

An opaque in-process `HostCapabilityBoundary` now separates authenticated host
bootstrap from parallel same-process authority chains. The host must retain and
least-privilege that capability; it is not cryptographic or process isolation.
