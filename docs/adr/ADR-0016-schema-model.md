# ADR-0016: Closed Typed Schema Model

- **Status:** Accepted for Phase 3
- **Date:** 2026-07-14

## Context

Canonical security binding requires strict validation without relying on JSON, `Codable`, type erasure, coercion, or host dictionary behavior. Duplicate object fields must remain visible until SecureToolKit rejects them.

## Decision

Phase 3 accepts only host-parsed `StructuredValue` values: string, Boolean, signed `Int64`, unsigned `UInt64`, closed enum, ordered array, closed object, and an explicit always-rejected null marker. `StructuredObject` stores an array of `StructuredField` occurrences, never a dictionary, so duplicate keys cannot be silently collapsed.

`SchemaDefinition` is a finite inline tree rooted at `ObjectSchema`. Fields are explicitly required or optional. There are no default values, nullable fields, additional properties, maps, references, cycles, unions, polymorphism, floating point, binary, date, URL, UUID, regex, or implicit conversions. Schema model version 1 is closed; unknown versions reject.

## Consequences

- The host owns wire parsing and must preserve duplicate field occurrences and exact integer types.
- Unsupported values are unrepresentable; textual numeral candidates fail as strings rather than being coerced.
- Inline trees cannot be cyclic and are bounded by depth and node count.
- Schema changes require an explicit schema identity/version contract; no compatibility inference exists.

## Alternatives considered

- **JSON or `Codable`:** rejected because parsing and synthesized serialization are outside Phase 3 and can erase duplicates or introduce evolution semantics.
- **`Dictionary<String, Any>`:** rejected because it erases duplicates, uses type erasure, and invites coercion.
- **General schema language:** rejected because its complexity and ambiguous features exceed the deterministic security subset.

## Open questions

Schema publication, administrative authentication, and migration governance remain host concerns. A future schema-model version must be a separate reviewed decision and is not implicitly compatible with version 1.

## RC0.1 amendment

The closed vocabulary adds `resourceID`, a reviewed typed semantic for exact
authority-relevant resource values. It is not an arbitrary field path. A
`ToolDefinition` retains the complete schema tree, and validation rejects equal
schema ID/version with different structure.
