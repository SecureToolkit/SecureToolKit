# ADR-0027: Decision precedence and conflict resolution

- **Status:** Accepted
- **Date:** 2026-07-15

## Decision

Every bounded rule is evaluated. There is no first-match behavior or priority.
Indeterminate state denies globally. Otherwise deny dominates confirmation, which
dominates allow. No eligible matched allow/confirmation path means deny. Reasons
and matches use stable exact ordering.

## Consequences

Insertion order cannot weaken a decision and policy conflicts fail closed. Policy
authors cannot use ordering as hidden control flow.
