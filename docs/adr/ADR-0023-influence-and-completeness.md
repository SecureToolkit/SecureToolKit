# ADR-0023: Influence and Completeness

- **Status:** Accepted for Phase 4
- **Date:** 2026-07-15

## Context

Indirect injection operates through material that shaped a proposal even when
that material does not appear in final arguments. An empty list cannot safely
mean that no influence existed, and no collector has metaphysical visibility.

## Decision

Represent influence separately from provenance using bounded records with exact
IDs, closed kinds, privacy-safe references, optional provenance IDs, parent IDs,
and one collection-boundary ID. Validate duplicate/missing/cross-boundary parent
references, cycles, node/edge limits, and deterministic ordering.

Completeness is `unknown`, `partial`, or `complete` per exact collection
boundary. Raw complete claims require an attestation reference and become
validated complete only with fresh exact-scope `influenceCollector` evidence
that commits to the boundary and complete, unique, sorted influence-ID set.
Adding, removing, or substituting a record does not match that evidence.
Complete means every influence visible within that documented boundary was
reported. Multiple boundaries remain separate and never become one global
complete result.

## Consequences

- Empty unknown and empty attested-complete collections are distinct.
- Missing collection declarations become unknown rather than complete.
- A model can submit a raw complete claim but cannot make it validate without
  host collector evidence.
- Influence may be represented even when absent from canonical arguments.
- Hosts can still omit an entire unseen boundary; high-risk future policy must
  treat unknown/incomplete coverage conservatively.

## Alternatives considered

- **Flat list with implicit completeness:** rejected because absence becomes
  ambiguous.
- **One global complete flag:** rejected because collectors have different
  visibility.
- **Unbounded arbitrary graph:** rejected because Phase 4 only needs bounded
  parent relationships and cycle validation.
