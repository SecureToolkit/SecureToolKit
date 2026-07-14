# ADR-0012: Tool Identity and Version Format

- **Status:** Accepted for Phase 2
- **Date:** 2026-07-14

## Context

Tool lookup must be exact, deterministic, resistant to Unicode/confusable collisions, and independently version-bound. Silent normalization can cause policy and execution to see different identities.

## Decision

`ToolID` uses exact lowercase ASCII with 2–8 dot-separated segments, 1–32 bytes per segment, and 128 bytes total. Segments contain `a-z`, `0-9`, or interior `-`, with alphanumeric ends. Invalid input is rejected without trimming, lowercasing, normalization, repair, or aliases.

`ToolVersion` is a canonical positive `UInt64` generation. Zero, leading zeros, signs, dotted syntax, labels, whitespace, and overflow reject. Lookup always requires exact ToolID and ToolVersion; no latest-version API exists.

`ToolDefinitionID` is a separate 1–64 byte lowercase ASCII alphanumeric/hyphen identifier. The registry rejects duplicate resolution identity and reused definition identity.

## Consequences

- Unicode normalization and most visual-confusable attacks are removed from the identity space.
- Human-friendly semantic versions and compatibility aliases are unavailable.
- Hosts must validate external model text before it becomes typed identity.
- A changed registered contract receives a new numeric version and definition ID.

## Alternatives considered

- **General Unicode with normalization/confusable tables:** rejected as a larger and more error-prone security surface.
- **Semantic versioning:** rejected because Phase 2 needs exact generations, not compatibility ranges.
- **Silent lowercase/trim:** rejected because repair can bind a proposal to an unintended identity.
- **Latest-version lookup:** rejected because it is unstable and enables substitution.

## Open questions

- Namespace ownership and administrative delegation across organizations.
- Whether a future major release needs a migration mechanism for legacy external tool names; aliases remain prohibited unless exact security binding can be preserved.
