# ADR-0013: Registry Snapshots and Publication

- **Status:** Accepted for Phase 2
- **Date:** 2026-07-14

## Context

In-flight consumers must retain a stable registry while administrators publish later configuration. Publication must not depend on ambient state or expose a partial registry after validation failure.

## Decision

Use a mutable value-semantic `ToolRegistryDraft` and an immutable `Sendable` `ToolRegistrySnapshot`. The host explicitly supplies a validated snapshot ID and numeric generation. Initial publication requires version 1; successors require the same ID and exactly previous generation plus one.

Publication validates the complete definition set and either returns one snapshot or throws a typed safe error. It reads no clock, randomness, locale, environment, network, filesystem, or global state. Definitions are sorted by exact ToolID, numeric ToolVersion, then ToolDefinitionID. Lookup is exact only.

Publication is an authority-sensitive host configuration call, but the core does not authenticate administrators. The host must withhold the call when administrative authority is missing or indeterminate. No proposal type can publish.

## Consequences

- Old snapshots remain safe and unchanged across new publication.
- Equivalent inputs publish equal ordered snapshots regardless of insertion order.
- Snapshot-bound references include the complete immutable definition value, so stale or structurally substituted use rejects even if a host mistakenly reuses snapshot ID/version. This is not a cryptographic commitment.
- Hosts must implement administrative authentication and distribution outside the core.
- The bounded snapshot is an in-memory value; there is no persistence or remote registry.

## Alternatives considered

- **Global mutable registry or singleton:** rejected because it creates hidden state and in-flight mutation.
- **Actor-owned registry:** unnecessary because pure value publication and immutable reads need no shared coordinator.
- **Hash-derived snapshot identity:** rejected because Phase 2 does not need a cryptographic format and explicit host identity is clearer.
- **Partial publication:** rejected because missing definitions create ambiguous security state.

## Open questions

- Authenticated administrative protocol, distribution, revocation, and rollback governance.
- Enforcement of global snapshot ID/version uniqueness across independent publishers.
- Whether later deployments require cryptographic snapshot attestations; that decision must not reuse non-cryptographic Phase 2 equality as proof.
- History compaction beyond the bounded in-memory model.

## RC0.1 amendment

A registry definition now retains the complete exact `SchemaDefinition`, not
only its ID/version reference. Successor equality includes that schema content.
This closes same-ID/schema-version structural substitution without hashing.
