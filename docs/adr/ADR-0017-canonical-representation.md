# ADR-0017: Canonical Security Representation Version 1

- **Status:** Accepted for Phase 3
- **Date:** 2026-07-14

## Context

Approval, authorization, and audit will need one platform-independent security representation of exactly what was validated. A display rendering, general serializer, or cryptographic digest cannot define that meaning safely.

## Decision

`CanonicalRequest` is an opaque immutable value constructible only by successful `SchemaValidator` validation. Canonicalization version 1 emits bounded tagged, length-delimited bytes. Multi-byte integers and lengths use network byte order. Signed integers use their 64-bit two's-complement bit pattern. Printable-ASCII strings use their identical UTF-8 bytes.

The representation binds a format marker and canonicalization version; registry snapshot identity/version; tool identity/version; definition identity; schema identity/version; and the complete validated root object with field names, value type tags, lengths, counts, and values. It performs no hashing or cryptography. `canonicalBytes()` returns an independent copy.

Schema version and canonicalization version are separate closed types. Unknown versions reject; there are no compatibility or fallback rules.

## Consequences

- Tags and explicit lengths distinguish types and boundaries, preventing concatenation ambiguity.
- Exact bindings make changed identity, version, field presence, field name, type, or value produce different bytes.
- Equivalent object insertion orders produce identical bytes after validation.
- Canonical bytes are not authorization, a portable artifact, a digest, or a general wire serialization.
- Version 1 bytes are intentionally frozen and covered by a fixed conformance vector.

## Alternatives considered

- **Canonical JSON:** rejected because JSON number, Unicode, duplicate-key, and parser semantics exceed the selected subset.
- **Synthesized encoding:** rejected because it does not promise a stable security format.
- **Hash-only output:** rejected because Phase 3 must define inspectable canonical bytes before a later phase selects cryptographic commitments.

## Open questions

The future digest, cryptographic protection, algorithm agility, and portable authorization format remain Phase 6 decisions. They must consume canonical bytes without changing their meaning.

## RC0.1 amendment

`CanonicalRequest` structurally retains the exact `ToolDefinitionReference`,
complete `SchemaDefinition`, and resources derived from `resourceID` nodes. The
resource value uses a distinct canonical value tag. Exact request equality, not
identifier equality or bytes detached from their request value, is the security
continuity contract.
