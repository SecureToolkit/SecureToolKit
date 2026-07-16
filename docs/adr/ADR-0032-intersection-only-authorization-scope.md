# ADR-0032: Intersection-Only Authorization Scope

- Status: Accepted
- Date: 2026-07-15

## Context

Scope composition by union could turn independently narrow claims into broader
authority.

## Decision

Capabilities equal the intersection of definition maximum, host authority,
intent, request, and policy constraint. Resources equal the intersection of
canonical argument-derived resources, host authority, intent, request, and policy
constraint. Issuance recomputes these sets by filtering and requires exact
equality with constrained policy output. Values are bounded, unique, and ordered.

## Consequences

Authorization can only preserve or narrow prior upper bounds. Empty scope remains
empty and never means unrestricted. No source may contribute a value absent from
another required bound.

## RC0.1 amendment

Capabilities are definition ∩ host authority ∩ intent ∩ request ∩ policy.
Resources are argument-derived resources ∩ host authority ∩ intent ∩ request ∩
policy. Phase 4 requires the requested resource set to equal the argument-derived
set, preventing a caller from omitting an affected resource from policy.

ADR-0038 clarifies that the same equation admits exact empty resource sets for a
genuinely resource-free request. Empty contributes no authority and cannot satisfy
a nonempty canonical resource requirement.
