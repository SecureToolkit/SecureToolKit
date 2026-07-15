# ADR-0018: Deterministic Field Ordering

- **Status:** Accepted for Phase 3
- **Date:** 2026-07-14

## Context

Object input order and hash iteration order vary across parsers, processes, and platforms. Arrays, in contrast, commonly express intentional sequence. Canonical security bytes cannot inherit ambient collection ordering.

## Decision

Object schemas sort their unique restricted ASCII `FieldName` values by exact byte order at construction. Validation walks that schema order and emits only present fields in the same order. Input object order is ignored after duplicate and unknown-field checks. Field names are encoded into canonical bytes.

Array order and duplicate array elements are significant and are emitted unchanged. Object duplicate fields always reject; they are never resolved using first-wins or last-wins behavior. `Set` membership may detect duplicates, but no canonical output iterates a set or dictionary.

## Consequences

- Every permutation of one valid object produces identical canonical bytes.
- Reordering an array produces different bytes.
- Optional absence is distinct from presence with an empty or zero value.
- Canonical output is independent of Swift hash seeding and host dictionary order.

## Alternatives considered

- **Preserve object input order:** rejected because logically equivalent objects would differ.
- **Sort arbitrary Unicode names:** rejected because Phase 3 restricts names to exact lowercase ASCII.
- **First/last duplicate wins:** rejected because it enables parser differentials and argument smuggling.
