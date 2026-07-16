# ADR-0039: Complete authorization-consumption binding

- Status: Accepted
- Date: 2026-07-16

## Context

The Phase 6 replay scope omitted policy, effective scope, lifetime, generation,
host domain, and complete snapshot content. Future storage keyed only by caller
IDs could collapse materially different authorizations.

## Decision

`AuthorizationConsumptionBinding` structurally retains authorization ID and
version/generation, complete authorization binding, effective scope, lifetime,
freshness, replay ID, consumption ID, and the mandatory single-use contract.
Validation returns this complete value.

The value is not a receipt, reservation, uniqueness claim, mutation, store
operation, or proof of consumption. The older replay scope is correlation-only.
A future host store must atomically reject a second successful consumption of
the complete logical binding and define namespace and collision handling; it
must not key solely on replay or consumption IDs.

## Consequences

Materially different authorizations sharing descriptive IDs remain structurally
distinguishable. Storage, I/O, hashing, and consumption remain deferred.

