# ADR-0025: Policy representation and bounded condition model

- **Status:** Accepted
- **Date:** 2026-07-15

## Decision

Policies use immutable typed values and the closed `all`/`any`/predicate condition
tree. Negation, priorities, closures, scripts, arbitrary fields, parsing, and
semantic classifiers are excluded. Empty, duplicate, deep, wide, or oversized
trees reject. Compound order is semantically irrelevant. Strict indeterminate
propagation causes global denial.

## Consequences

Review and evaluation remain finite and deterministic. Some useful policy forms
must be expressed positively or deferred. Adding a predicate is a security API
change requiring an ADR, tests, and a versioning decision.

## RC0.1 amendment

Every collection-valued predicate rejects an empty operand at publication.
Universal evaluation therefore cannot turn an empty inclusion request into a
match through vacuous truth. Duplicate and bounded-size checks apply uniformly.
