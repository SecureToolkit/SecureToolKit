# ADR-0022: Provenance and Trust Upgrades

- **Status:** Accepted for Phase 4
- **Date:** 2026-07-15

## Context

Source labels, registered tools, local transport, and model assertions do not
prove content integrity or correctness. Transformation lineage can also destroy
meaning while retaining a superficially trusted origin.

## Decision

Represent public `ProvenanceClaim` values separately from controlled validated
records. Claims contain exact IDs, a small closed source taxonomy, privacy-safe
external evidence references, bounded ordered transformations, and an optional
attestation reference. They contain no raw content or caller-selectable trusted
state.

Missing provenance produces explicit unknown coverage. Known source classes are
untrusted without evidence. A fresh exact-scope `provenanceAuthority`
attestation structurally bound to the exact ID, source, evidence reference, and
ordered transformations may yield `hostVerified`, meaning only that the record and allowed
lineage were host attested—not that referenced content is correct or safe.

A changed record under the same ID does not match the evidence.

Extracted, filtered, and redacted lineage may be verified. Summary, translation,
model generation, and combination prevent Phase 4 trust upgrade. Trust never
propagates transitively.

## Consequences

- Direct user input, tool output, application state, and host-generated values
  are not trusted merely because of source class or transport.
- An attempted unsupported upgrade rejects instead of downgrading silently.
- Raw content remains outside the library and error surface.
- Future policy can distinguish unknown, untrusted, and host-verified lineage
  without treating verification as authorization.

## Alternatives considered

- **Boolean trusted flag on claims:** rejected because callers/models could
  select it.
- **Trust all registered tool output:** rejected because registration says
  nothing about arbitrary returned content.
- **Semantic transformation verifier:** rejected as nondeterministic and outside
  Phase 4.
