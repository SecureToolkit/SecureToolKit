# ADR-0026: Policy snapshots and publication

- **Status:** Accepted
- **Date:** 2026-07-15

## Decision

Host administration stages validated definitions in a value-semantic draft and
publishes an all-or-nothing immutable snapshot. Identity and numeric versions are
exact. There is no latest lookup. Successors retain history and permit one-way
lifecycle transitions; retired entries are inspectable but ineligible.

## Consequences

Evaluation is reproducible against an explicit snapshot. The API validates policy
shape but does not authenticate administrators, persist, distribute, sign, or
revoke snapshots.

## RC0.1 amendment

Policy publication requires the opaque host capability boundary and each snapshot
retains its exact identity. Authorization issuance rejects a structurally valid
policy snapshot published under a parallel boundary, even when IDs, versions,
rules, and decisions are otherwise equal.

## RC0.2 supersession

ADR-0036 requires an exact policy-administration authority and rejects mixed
input/snapshot domains before rule evaluation. Snapshots strongly retain the
actual boundary object rather than only its `ObjectIdentifier`.
