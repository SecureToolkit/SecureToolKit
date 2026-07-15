# ADR-0009: Phase 1 Serialization Policy

- **Status:** Accepted for Phase 1
- **Date:** 2026-07-14

## Context

Adding `Codable` for convenience would create an apparent wire representation before schema validation and canonicalization are designed. Security bindings cannot depend on an accidental synthesized encoding.

## Decision

No Phase 1 public security-domain type conforms to `Codable`, `Encodable`, or `Decodable`. `ToolProposal` accepts a host-defined immutable generic argument value, explicitly described as unvalidated and non-canonical. Phase 1 defines no JSON model, schema language, artifact encoding, or canonical bytes.

## Consequences

- Hosts cannot mistake synthesized encoding for security canonicalization.
- Examples can model proposal values without a serialization commitment.
- Phase 3 is free to select strict structured-value validation and canonicalization based on threat analysis; it need not add decoding.
- The generic proposal shell is pre-1.0 scaffolding and may change when Phase 3 establishes the normative representation.

## Alternatives considered

- **Synthesized `Codable`:** rejected because it is not canonical and accepts evolution semantics not yet reviewed.
- **Opaque bytes or string:** rejected because choosing a byte/text container would still imply representation and encoding responsibilities.
- **JSON enum now:** rejected because schema and number/Unicode rules belong to Phase 3.
