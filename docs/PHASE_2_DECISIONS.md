# Phase 2 Decisions

## RC0.1 amendment

The earlier schema-reference-only separation is superseded for exact continuity:
`ToolDefinition` now retains one complete immutable `SchemaDefinition` while
remaining non-executable and non-authoritative. See `RC0_1_MIGRATION.md`.

Phase 2 implements the deterministic Tool Registry only. It does not implement schema validation, canonical arguments, authenticated intent, provenance verification, policy, authorization, confirmation, audit integrity, adapters, persistence, networking, or execution.

## Identity syntax

### Tool identifiers

`ToolID` accepts exact lowercase ASCII using these rules:

- 2–8 segments separated by `.`;
- 1–32 bytes per segment and 128 bytes total;
- segment characters are `a-z`, `0-9`, and `-`;
- every segment begins and ends with an alphanumeric character;
- no empty segments, repeated separators, leading/trailing separator, whitespace, uppercase, underscore, non-ASCII, or Unicode lookalike;
- no trimming, case folding, Unicode normalization, repair, alias, or fallback.

The ASCII restriction intentionally eliminates Unicode normalization equivalence and most visual-confusable identity attacks. Invalid text remains invalid rather than being rewritten into another identity.

### Tool versions

`ToolVersion` is a positive `UInt64` generation with canonical decimal text. Zero, leading zeros, signs, whitespace, dotted versions, semantic-version labels, and overflow reject. Comparison is numeric and lookup is exact. There is no “latest” operation.

### Definition and snapshot identifiers

`ToolDefinitionID` independently identifies one immutable definition. It uses 1–64 lowercase ASCII alphanumeric/hyphen bytes with alphanumeric ends. It is unique within a snapshot and cannot be reused for another tool/version.

`ToolRegistrySnapshotID` uses the same syntax and identifies one logical registry history. `ToolRegistrySnapshotVersion` is a positive numeric generation. Initial publication requires 1; successor publication requires exactly the previous generation plus one.

## Definition identity

The resolution identity is the exact pair `(ToolID, ToolVersion)`. `ToolDefinitionID` is an independent administrative identity for that immutable registration. Duplicate resolution identities and reused definition IDs reject complete publication.

Within a registry history, content attached to an existing resolution identity cannot change. Lifecycle may move one way, but changing metadata, capability declarations, or definition ID requires a new `ToolVersion` and new `ToolDefinitionID`.

## Publication and snapshots

`ToolRegistryDraft` is a mutable value-semantic staging type. It grants no administrative authority. Only an authenticated host configuration path may call publication in a real integration; the core cannot authenticate administrators and exposes no proposal-to-publication path.

Publication is a deterministic all-or-nothing transformation. It reads no time, randomness, locale, environment variable, network, filesystem, or process-global state. Failure returns no partial snapshot.

`ToolRegistrySnapshot` is an immutable `Sendable` value. Publishing a successor constructs a new snapshot without mutating its predecessor. Definitions are exposed in deterministic order:

1. exact ASCII `ToolID` text;
2. numeric `ToolVersion`;
3. exact `ToolDefinitionID` text.

Equivalent complete inputs produce equal snapshots regardless of insertion order.

## Lifecycle and retirement

Lifecycle has three closed states:

- `active`: eligible for ordinary exact lookup;
- `deprecated`: eligible for ordinary exact lookup with explicit deprecated lifecycle;
- `retired`: retained for historical inspection and rejected by ordinary lookup.

New definitions must begin active. Allowed transitions are active to active/deprecated/retired, deprecated to deprecated/retired, and retired to retired. Reactivation is forbidden. A successor retains every prior definition; retirement is represented by a retained tombstone rather than removal.

`inspectDefinition(id:)` is the separate historical path and returns retired content without making it eligible or authoritative.

## Snapshot-bound references

`ToolDefinitionReference` binds snapshot ID/version and the complete immutable `ToolDefinition` value. It is non-authoritative in-memory data. Exact lookup rejects a different snapshot as stale and uses structural equality to reject conflicting content even if a host mistakenly reuses snapshot ID/version. This is not canonical serialization or a cryptographic commitment. Later decisions and authorizations may bind a future normative commitment, but Phase 2 implements neither.

## Metadata boundaries

Security-relevant classification fields are closed enums for risk, side effect, reversibility, lifecycle, and maximum capability declarations. These may constrain future policy but can never grant or expand authority.

Human-facing display metadata consists of a title and safe summary. Both are exact nonempty printable ASCII, reject leading/trailing spaces, and are bounded to 80 and 240 bytes. This conservative Phase 2 rule excludes controls, bidirectional markers, Unicode ambiguity, and embedded localization. Localization remains a host display concern and is never registry identity or policy authority.

Non-authoritative descriptive metadata contains only an optional typed documentation reference of at most 64 lowercase ASCII bytes. It is not a URL, endpoint, tag dictionary, selector, or command.

## Capability boundary

Phase 2 provides a closed scaffolding vocabulary:

- `data.read`
- `data.write`
- `communication.external`
- `financial.transfer`
- `resource.delete`

A `Capability` is a maximum classification only—not a grant, host entitlement, user intent, policy result, or authorization. Definitions require 1–16 unique declarations. Unknown, empty, duplicate, or excessive declarations reject. Phase 2 deliberately attaches no `ResourceID` or free-form constraint; at the Phase 2 boundary, capability intersection and resource scope were deferred.

RC0.1 later resolved resource derivation through reviewed Phase 3
`FieldKind.resourceID` nodes and carried those exact values through Phase 4–6.
This amendment does not add resource semantics to the Phase 2 registry itself.

## Lookup and errors

Lookup always requires exact `ToolID` and `ToolVersion`. It distinguishes unknown tool, unknown version, retired definition, stale snapshot, reference mismatch, and impossible ambiguity. It never selects another version.

`ToolRegistryError` contains a stable reason, optional safe field category, and optional documented limit. It contains no rejected raw input, metadata text, secret, or model content.

## Resource limits

| Resource | Limit |
|---|---:|
| ToolID | 128 bytes |
| ToolID segments | 8 |
| ToolID segment | 32 bytes |
| Tool/snapshot version | 20 decimal digits and `UInt64` range |
| Definition/snapshot ID | 64 bytes |
| Definitions per snapshot | 1,024 |
| Capabilities per definition | 16 |
| Display title | 80 printable ASCII bytes |
| Safe summary | 240 printable ASCII bytes |
| Documentation reference | 64 bytes |

Limits are deterministic, public, and enforced without truncation.

## Deferred decisions

- Schema identity, typed-value validation, argument limits, and canonical security representation were resolved in Phase 3 without decoding or general serialization.
- Authenticated intent and provenance attestations: Phase 4.
- Production capability taxonomy, resource constraints, and intersection: Phase 5.
- Authorization binding, protection, expiry, and consumption: Phase 6.
- Confirmation, audit integrity, adapters, persistence, and execution: later named phases.
- Authenticated registry-administration protocols, revocation distribution, and history compaction remain host/governance questions; Phase 2 only defines the deterministic core transformation.
