# ADR-0019: String and Integer Policy

- **Status:** Accepted for Phase 3
- **Date:** 2026-07-14

## Context

Unicode normalization, invisible controls, locale formatting, floating point, and permissive numeral parsing can cause policy and execution to bind different meanings.

## Decision

String values accept empty or exact printable ASCII bytes `0x20...0x7E` up to 1,024 bytes. SecureToolKit never normalizes or trims. U+0020 spaces, including leading/trailing spaces, are preserved. All non-ASCII and non-printable values reject, including embedded NUL, tabs, line breaks, bidirectional formatting controls, private-use values, and canonically equivalent Unicode spellings. Version 1 therefore has no Unicode normalization or Unicode-database dependency.

Signed integers use the complete `Int64` range. Unsigned integers use the complete `UInt64` range. Structured numeric cases contain integer values, not text. SecureToolKit performs no numeral parsing. Therefore `+1`, leading-zero forms, `-0`, whitespace, hexadecimal, octal, scientific notation, NaN, Infinity, and overflow cannot become integers through this API; when supplied as strings to an integer field they reject as type mismatches. Signed and unsigned values have different canonical type tags.

Closed enum values use exact restricted lowercase ASCII case names. Case folding, aliases, trimming, and whitespace are forbidden.

## Consequences

- Canonical bytes never depend on locale, Foundation formatting, floating point, Unicode normalization, or Unicode property databases.
- Hosts must not coerce or repair ambiguous numeral text before supplying structured values.
- Hosts that require internationalized values need a future reviewed schema/canonicalization version or an application-level ASCII-safe identifier contract.
- Empty strings are valid; null and missing remain separate and are governed by field requirement.

## Alternatives considered

- **General Unicode string values:** deferred because Swift canonical-equivalence semantics and evolving Unicode property databases complicate a frozen cross-platform security representation.
- **Normalize to NFC:** rejected because silent normalization changes input and adds cross-version normalization dependencies.
- **Arbitrary precision integers:** rejected because a fixed 64-bit range has simpler cross-platform bounds and encoding.
- **Decimal text parsing:** rejected because the host has already parsed structured values and Phase 3 is not a parser.
