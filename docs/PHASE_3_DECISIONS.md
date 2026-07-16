# Phase 3 Decisions

## RC0.1 exact schema and resource binding

The exact schema structure is registry-owned and retained by `CanonicalRequest`.
Same schema ID/version with different content rejects. `FieldKind.resourceID` is
the only reviewed argument-to-resource semantic; validated values become
deterministic `boundResources`. No byte parsing or arbitrary field path exists.

Phase 3 implements strict validation of host-parsed structured values and canonical request generation only. It implements no JSON or text parser, general serialization, normalization, policy, authenticated intent, provenance attestation, authorization, confirmation, audit integrity, networking, persistence, hashing, cryptography, adapter, or execution behavior.

## Schema and value model

- `SchemaDefinition` is identified by `SchemaID` and the closed `SchemaVersion.v1`.
- `ToolDefinition.schemaDefinition` binds complete exact schema content and derives
  its ID/version reference. Changing any schema structure is a definition-content
  change requiring a new `ToolVersion` and `ToolDefinitionID`.
- The root is a closed `ObjectSchema`. Inline field kinds are string, Boolean, `Int64`, `UInt64`, closed enum, ordered array, and closed object.
- Inline schemas are finite value trees. There are no references or cycles.
- Fields are `.required` or explicitly `.optional`. Missing optional fields are absent; there are no defaults.
- Null is not a schema kind. `StructuredValue.null` exists only to produce explicit `unexpectedNull` rejection.
- `StructuredObject` contains field occurrences, not a dictionary, so duplicate keys remain detectable.
- Unsupported types are not representable. There is no type erasure or coercion.

## Validation model

`SchemaValidator.canonicalRequest(for:schema:proposal:canonicalizationVersion:)` is a pure deterministic transformation. It first checks exact proposal-versus-lookup identity and the tool definition's schema binding, then validates the entire closed object tree. Any failure returns `SchemaValidationError` with a stable reason, a safe schema-derived `FieldPath` where available, and an optional public limit. Errors never include rejected raw values.

Validation rejects unknown fields, duplicate occurrences, missing required fields, any null, type mismatch, unknown enum cases, unsafe strings, excessive object/array/string size, excessive nesting, schema limits, schema mismatch, and canonical-size overflow. No partial `CanonicalRequest` is returned.

## Ordering

Field and enum names are exact 1...64 byte lowercase ASCII alphanumeric/hyphen identifiers with alphanumeric ends. Object schemas reject duplicate names and sort fields by exact ASCII byte order. Validation emits present object fields in schema order, regardless of input insertion order. Arrays retain exact input order and allow duplicate elements.

No canonical output iterates a dictionary, set, or unordered collection.

## String policy

- Empty or exact printable ASCII bytes `0x20...0x7E`; these bytes are also the UTF-8 canonical bytes.
- No trimming, repair, case folding, or normalization.
- Empty strings and ordinary leading/trailing spaces are valid and preserved.
- All non-ASCII values reject. There is no Unicode normalization or Unicode-database dependency in version 1.
- Embedded NUL, tab, newline, and bidirectional format controls reject as non-printable/non-ASCII.
- Maximum 1,024 UTF-8 bytes.
- Ordinary ASCII spaces, including leading/trailing spaces, are valid and preserved.

## Integer policy

- Signed range: `Int64.min...Int64.max`.
- Unsigned range: `UInt64.min...UInt64.max`.
- The library accepts typed integer values and never parses numeric text.
- Text such as `+1`, `01`, `001`, `-0`, whitespace-padded forms, hexadecimal, octal, scientific notation, NaN, Infinity, or overflow is not coerced. A string supplied to an integer field rejects.
- Signed values encode as an eight-byte two's-complement bit pattern; unsigned values encode as eight-byte magnitude. Distinct tags separate the domains.

## Canonical representation version 1

The opaque byte sequence contains:

1. ASCII marker `STKCRQ` plus a zero delimiter;
2. canonicalization version as unsigned 16-bit network byte order;
3. tagged registry snapshot ID and unsigned 64-bit generation;
4. tagged tool ID and unsigned 64-bit version;
5. tagged definition ID;
6. tagged schema ID and unsigned 16-bit schema version;
7. tagged canonical root object.

Value tags distinguish string, false, true, signed integer, unsigned integer, enum, array, and object. Strings carry unsigned 32-bit byte lengths. Short identifiers and field names carry unsigned 16-bit lengths. Arrays carry unsigned 32-bit counts. Objects carry unsigned 16-bit counts and encode every present field name before its tagged value. All lengths and integers use network byte order.

Tags and lengths make the representation self-delimiting and collision-free within the supported Phase 3 domain. Canonical bytes are not a general serializer, hash, signature, authorization, or execution token. A fixed conformance vector freezes version 1.

## Limits

| Resource | Limit |
|---|---:|
| Schema ID | 64 UTF-8 bytes |
| Field or enum name | 64 ASCII bytes |
| Object fields | 64 |
| Enum cases | 64 |
| Array elements | 64 |
| String value | 1,024 UTF-8 bytes |
| Nesting depth including root | 8 |
| Inline schema nodes | 256 |
| Canonical request | 65,536 bytes |

Limits reject without truncation.

## Host parsing contract

The host remains responsible for parsing external bytes. It must preserve duplicate object occurrences, exact string scalar content, signed-versus-unsigned integer type, and rejection of unsupported or ambiguous wire forms. A permissive host parser that converts `+1` or `01` into an integer destroys evidence that Phase 3 cannot recover. Executor conformance must later consume the validated canonical meaning rather than independently reinterpret the original wire input.

## Deferred decisions

- Intent, provenance, influence, trust attestation, and authenticated security context: Phase 4.
- Policy representation and capability intersection: Phase 5.
- Cryptographic commitment, artifact protection, trusted time, and atomic consumption remain outside RC0.1 and require separately approved work.
- Confirmation, audit integrity, adapters, persistence, and execution: later named phases.
- Schema administration, distribution, rollback, and cross-version migration remain host/governance questions.

Before production use, schema distribution must authenticate administrative origin and preserve immutable content. RC0.1 no longer trusts `SchemaID`/`SchemaVersion` alone: `ToolDefinition` owns the complete schema, `SchemaValidator` compares it structurally, and `CanonicalRequest` retains it. SecureToolKit still does not implement a schema registry, administrative attestation, distribution protocol, or rollback facility.

## RC0.2 structural continuity clarification

`CanonicalRequest` retains a privacy-safe controlled
`ProposalAssessmentReference` outside canonicalization v1 bytes. Equal v1 bytes
therefore do not imply complete request structural equality. They also do not
commit complete schema/definition metadata, policy, host authority, lineage,
lifetime, replay, or authorization state. Future approvals, audit commitments,
signatures, hashes, or portable artifacts must bind a complete versioned envelope
or introduce a new canonicalization version. No v1 byte changed in RC0.2.
