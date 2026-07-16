# ADR-0003: Authorization Model

- **Status:** Accepted for Phase 0
- **Date:** 2026-07-14

## Context

A boolean allow result is easy to replay, misapply, or detach from the exact action evaluated. High-assurance systems need explicit proof of what was authorized, for whom, under which policy, and for how long.

## Decision

SecureToolKit will issue a scoped `Authorization` only after all invariant checks and any required confirmation succeed. It binds authenticated subject/context, exact tool and definition versions, canonical arguments, intent, granted capabilities, policy/decision, confirmation where applicable, finite lifetime, and a single-use/idempotency identity.

Authorization is never reusable and never broader than the intersection of
definition maximum, host authority, user intent, requested scope, and policy.
Resource authority must additionally originate in reviewed canonical arguments.
The executor requires the artifact, verifies exact request matching, and
atomically consumes it before side effects.

## Consequences

- Changed arguments or context require a new evaluation and, where applicable, a new confirmation.
- Single-use security requires a defined atomic facility; an in-memory flag is not a complete distributed solution.
- Authorization format and cryptographic protection remain undecided, so Phase 0 makes no representation promise.

## Alternatives considered

- **Boolean allow:** rejected because it is not bindable or independently verifiable.
- **Long-lived bearer token:** rejected because replay and scope are too broad.
- **Executor receives `PolicyDecision`:** rejected because a decision is evidence, not execution authority.

## Open questions

Opaque versus portable artifact, protection algorithms, trusted time semantics, revocation, atomic consumption, and distributed idempotency must be decided before Phase 6 implementation.

## RC0.1 amendment

The host-authority term is now an explicit immutable capability/resource ceiling
bound to one opaque host capability boundary. Resource scope additionally comes
from reviewed typed canonical arguments and cannot be supplied solely by the host.
