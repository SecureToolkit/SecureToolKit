# ADR-0038: Exact resource-free semantics

- Status: Accepted
- Date: 2026-07-16

## Context

Phase 3 validly produced `boundResources == []`, while Phase 4 rejected empty
host and intent resource scopes. The protocol had a valid state with no
successor.

## Decision

Exact empty resource sets are valid for genuinely resource-free tools. Empty
means no resource authority; it is never wildcard, all resources, missing, or a
sentinel. Capabilities remain nonempty where required.

Canonical, host, intended, requested, policy-constrained, effective, and
validated resource sets must agree through the existing subset/intersection
rules. A nonempty canonical set cannot be paired with empty requested, intended,
or host ceilings. Policy cannot add resources.

## Consequences

No fake `global`, `none`, or `self` resource is needed. Tools with
authority-relevant resource arguments must continue to use reviewed
`resourceID` schema nodes.

