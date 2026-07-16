# ADR-0014: Definition Lifecycle and Retirement

- **Status:** Accepted for Phase 2
- **Date:** 2026-07-14

## Context

Removing or mutating a tool definition can turn an in-flight exact reference into a substituted meaning. Deprecated tools must remain visible while retired tools must not be selected through ordinary lookup.

## Decision

Use closed lifecycle states `active`, `deprecated`, and `retired`. New definitions start active. Active may remain active or transition to deprecated/retired; deprecated may remain deprecated or transition to retired; retired remains retired. Reactivation is forbidden.

A successor retains every earlier definition. Same-version definition identity, capabilities, and metadata are immutable; only an allowed lifecycle transition may change. Ordinary exact lookup returns active and deprecated definitions, including explicit lifecycle, and rejects retired definitions. `inspectDefinition(id:)` is the separate historical path.

## Consequences

- Retirement publishes a new snapshot and never mutates the previous one.
- Tombstone retention prevents silent removal and same-history identity reuse.
- Metadata or capability changes require a new tool version and definition ID.
- Snapshot size grows with history and is bounded by the registry definition limit.

## Alternatives considered

- **Delete definitions:** rejected because absence loses retirement evidence and permits identity reuse.
- **Allow reactivation:** rejected because old retirement decisions and cached references would become ambiguous.
- **Mutate one live record:** rejected because in-flight readers would observe TOCTOU behavior.
- **Return retired definitions from normal lookup with a flag:** rejected because callers could ignore the flag.

## Open questions

- Authenticated emergency revocation beyond ordinary successor distribution.
- Safe history compaction and archival when the 1,024-definition bound is approached.
- Cross-registry migration without weakening exact snapshot binding.

## RC0.1 amendment

`CanonicalRequest` now retains the complete snapshot-bound definition, including
lifecycle. Phase 4 exact-reference equality prevents an old active/deprecated
classification from being substituted even when descriptive IDs are reused.
