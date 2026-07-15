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
