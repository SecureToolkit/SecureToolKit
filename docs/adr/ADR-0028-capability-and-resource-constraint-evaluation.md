# ADR-0028: Capability and resource constraint evaluation

- **Status:** Accepted
- **Date:** 2026-07-15

## Decision

Every non-deny rule declares exact capability/resource ceilings. Evaluation filters
the Phase 4 requested sets through every matched ceiling and permits a non-deny
result only when every requested item survives. Empty means none. Resources are
exact identifiers; no wildcard, prefix, regex, hierarchy, alias, or ownership
inference exists. Canonical bytes are not parsed.

## Consequences

Policy cannot add or union scope. The original deferral of argument-derived
resource facts was closed by the accepted RC0.1 amendment below.

## RC0.1 amendment

The deferral is closed by `FieldKind.resourceID`. Resource constraints operate
only on the exact argument-derived set carried by `CanonicalRequest`, after host
authority and intent ceilings. Canonical bytes are still never parsed.
