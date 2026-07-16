# ADR-0036: Role-specific host authority and domain closure

- Status: Accepted
- Date: 2026-07-16

## Context

Phase 4 represented all attestation roles and entitlement ceilings in one
`HostAuthority`. Phase 5 could also evaluate an input and policy snapshot from
different host capability domains before Phase 6 rejected issuance.

## Decision

One opaque `HostCapabilityBoundary` defines a host domain. Controlled values
privately retain that exact object and compare reference identity. A host may
create attenuated `HostAuthority` values for authentication, intent,
provenance, influence collection, delegation, and policy administration.

Role authorities compose only when they belong to one domain and carry one exact
entitlement ceiling. Each fact binds its exact issuer. Duplicate role issuers,
conflicting ceilings, role misuse, and cross-domain composition reject. Policy
publication requires a policy-administration authority. Policy evaluation
requires the boundary independently and rejects mixed domains before rules run.

A monolithic authority remains available for a deliberately trusted monolithic
host profile; examples must label it accordingly. This is in-process capability
discipline, not signatures or process isolation.

## Consequences

Hosts must retain the boundary and distribute attenuated authorities carefully.
Possession of the genuine boundary remains privileged. No authority is unioned
during composition, and artifacts do not expose the boundary object.

