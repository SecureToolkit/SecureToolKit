# ADR-0032: Intersection-Only Authorization Scope

- Status: Accepted
- Date: 2026-07-15

## Context

Scope composition by union could turn independently narrow claims into broader
authority.

## Decision

Capabilities equal the intersection of definition maximum, intent, request, and
policy constraint. Resources equal the intersection of intent, request, and
policy constraint. Issuance recomputes these sets by filtering and requires exact
equality with the constrained policy output. Values are bounded, unique, and
deterministically ordered.

## Consequences

Authorization can only preserve or narrow prior upper bounds. Empty scope remains
empty and never means unrestricted. No source may contribute a value absent from
another required bound.
