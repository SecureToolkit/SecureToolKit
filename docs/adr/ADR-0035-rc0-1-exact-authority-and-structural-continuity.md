# ADR-0035: RC0.1 Exact Authority and Structural Continuity

- Status: Accepted
- Date: 2026-07-16

## Context

The independent RC0 review found that identifier equality and host assertions
did not prove exact schema, tool-definition, resource, or authenticated host
authority continuity. It also found that a same-process caller could create a
parallel structural authority chain and that empty collection predicates could
match through vacuous truth.

## Decision

`ToolDefinition` owns one complete immutable `SchemaDefinition`.
`CanonicalRequest` retains the exact snapshot-bound `ToolDefinitionReference`,
the exact schema value, and resources derived only from reviewed
`FieldKind.resourceID` nodes during schema validation. Phase 4 requires requested
resources to equal those argument-derived resources.

Authenticated host bootstrap creates and retains one opaque
`HostCapabilityBoundary`. `HostAuthority` binds that exact in-process identity
and immutable capability/resource ceilings. Every applicable attestation must
bind the same authority. Policy and authorization scope are intersections of
definition, host authority, intent, requested scope, and policy, with canonical
resources additionally required for resource authority. Issuance and validation
require the externally retained boundary; values cannot recover it through the
public API.

Every policy predicate that accepts a collection rejects an empty operand at
publication. Empty policy constraints continue to mean a ceiling containing no
authority and therefore deny a nonempty request.

These are structural in-memory bindings. No hashing, cryptographic commitment,
trusted time, persistence, replay storage, confirmation, or execution is added.

## Consequences

- Same ID/version with different schema content rejects before canonicalization.
- Same identity with changed metadata, lifecycle, capability, schema, or other
  definition content cannot cross the Phase 3-to-4 boundary.
- Resource policy cannot depend solely on a caller-supplied resource claim.
- A parallel host boundary may construct internally coherent values, but those
  values fail validation against the application's retained boundary.
- A plugin that obtains the real boundary has the authority represented by that
  capability. Same-process secrecy and distribution remain host obligations.
- The `ToolDefinition`, host authority, issuer, and validator call sites require
  the RC0.1 source migration documented in `docs/RC0_1_MIGRATION.md`.

## Rejected alternatives

- Identifier-only continuity, because reuse permits substitution.
- Parsing canonical bytes, because canonical bytes are an output rather than a
  policy query language.
- Caller-supplied field paths, because they move schema semantics into unreviewed
  host assertions.
- Hashes or signatures, because cryptographic design remains out of scope.
- A public convenience validation path that derives the expected host boundary
  from the artifact, because it would erase the external trust anchor.

## Residual risk

Swift access control does not isolate mutually distrustful code in one process.
The host must retain and least-privilege the exact boundary object. Process
isolation or cryptographic authenticity would require a separately approved
design. Resource correctness also depends on tool-schema governance accurately
marking every authority-relevant resource value as `resourceID`.

## RC0.2 supersession

ADR-0036 replaces address-only boundary retention with a private strong object
reference and permits explicit same-domain role-specific authority composition.
ADR-0040 makes policy content continuity exact even when decision output is
observationally unchanged.
