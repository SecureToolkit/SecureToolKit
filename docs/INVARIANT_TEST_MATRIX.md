# Invariant Test Matrix Through Phase 2

Phase 2 implements registry identity and publication behavior only. “Structurally supported” means the current API avoids precluding an invariant; it does not claim later runtime enforcement. Registry-specific coverage does not imply policy or authorization behavior.

| Invariant | Status through Phase 2 | Evidence or deferral |
|---|---|---|
| INV-001 Models never authorize | Structurally supported | `ToolProposal` remains untrusted; `ToolRegistryDraft` accepts only `ToolDefinition`; `check_phase2_structure.py` rejects a proposal-to-publication path. Registry lookup and metadata explicitly grant no authority. Full enforcement: Phases 5–6. |
| INV-002 Authorization originates in authenticated host context | Structurally supported | `SecurityContext`, `UserIntentEnvelope`, and `Authorization` remain non-publicly constructible. Registry publication does not claim administrative authentication. Host attestation: Phase 4; issuance: Phase 6. |
| INV-003 Missing policy is denial | Deferred to Phase 5 | No policy loader or evaluator exists. |
| INV-004 Policy evaluation is deterministic | Deferred to Phase 5 | Registry publication and lookup are deterministic but are not policy evaluation. |
| INV-005 Unknown content fails closed | Partially covered for registry identity | `testInvalidToolIDClassesAreRejectedWithoutRepair`, generated control tests, invalid version tests, unknown capability tests, and closed metadata enums reject unsupported registry content. Schema decoding remains Phase 3. |
| INV-006 Approval binds to canonical arguments | Deferred to Phases 3 and 7 | No canonical arguments, approval response, or confirmation behavior exists. |
| INV-007 Authorization binds to the exact request | Structurally supported | `ToolDefinitionReference` now supplies exact snapshot/definition/tool/version registry bindings; `Authorization` remains non-constructible. Authorization binding is Phase 6. |
| INV-008 Provenance defaults to untrusted | Structurally supported | `TrustClass` remains only `unknown`/`untrusted`; `testUnknownTrustRemainsExplicitAndConservative`. Provenance verification remains Phase 4. |
| INV-009 Authorization expires | Deferred to Phase 6 | Registry snapshots read no clock and define no authorization time. |
| INV-010 Approval and authorization are single use | Deferred to Phases 6–7 | No consumption, persistence, approval response, or authorization behavior exists. |
| INV-011 Execution requires a valid authorization artifact | Structurally supported | No executor target/API exists and registry lookup is documented non-authoritative. Verification remains Phases 6 and 9. |
| INV-012 Execution remains outside SecureToolKit | Covered through Phase 2 | Both structural scripts reject executable targets, execution APIs, stored executable functions, callbacks, networking, and persistence. `ToolDefinition` has no implementation field. |
| INV-013 Capabilities cannot escalate | Registry boundary covered; full enforcement deferred | Closed IDs, maximum-only `Capability`, sorted unique declarations, and empty/duplicate/unknown/limit negative tests prevent registry declaration ambiguity. No grant or union/intersection API exists. Intersection with host authority/intent/policy remains Phase 5. |
| INV-014 Tool identity is unambiguous and version-bound | Covered for Phase 2 Registry | Positive/exact tests: `testValidToolIDExamplesAreAcceptedExactly`, `testValidToolVersionsAreCanonicalPositiveGenerations`, `testExactVersionLookupNeverFallsBack`. Negative/confusable tests: `testInvalidToolIDClassesAreRejectedWithoutRepair`, `testGeneratedASCIIControlsAreRejectedDeterministically`, `testInvalidAndAmbiguousToolVersionsAreRejected`. Collision tests: `testDuplicateExactToolAndVersionRejectsCompletePublication`, `testReusedDefinitionIDRejectsCompletePublication`, `testLifecycleVariantsStillCollideOnExactIdentity`. Version/retirement tests: exact lookup, unknown-version, deprecated, retired, and lifecycle-reactivation tests. Snapshot/staleness tests: old-snapshot immutability, successor validation, stale-reference, conflicting snapshot-identity reuse, equal-publication, permutation-order, and concurrent-read tests. |
| INV-015 Audit events are tamper-evident | Deferred to Phase 8 | No audit integrity behavior exists. |
| INV-016 Audit minimizes sensitive content | Structurally supported | Audit shell remains non-constructible; registry errors expose no raw rejected values. Audit event/redaction behavior remains Phase 8. |
| INV-017 Required security facilities never silently downgrade | Covered for Phase 2 registry failures; later facilities deferred | Invalid syntax, duplicates, lifecycle violations, stale references, unknown versions/capabilities, and limits return typed failure; publication is all-or-nothing and has no fallback. Security-facility dependency failures remain for their implementing phases. |

## Threat coverage added in Phase 2

| Threat or abuse case | Phase 2 mitigation and evidence | Residual boundary |
|---|---|---|
| T-003 Tool confusion | Restricted exact ASCII identity, no aliases/latest/fallback, collision rejection, deterministic ordering, explicit deprecated lifecycle | Human display semantics and host registry governance remain operational responsibilities. |
| T-006 TOCTOU and stale definition use | Immutable snapshots, retained old values, sequential successors, snapshot-bound references, stale-reference rejection | External resource state and later authorization expiry remain outside Phase 2. |
| T-009 Privilege escalation | Registry metadata and lookup explicitly grant no authority; publication has no proposal path | Host must authenticate administrators and later bind subject authority. |
| T-010 Capability escalation | Closed maximum-only vocabulary; unknown/empty/duplicate declarations reject; no grant/intersection API | Production taxonomy and intersection are Phase 5. |
| T-011 Tool substitution | Exact tool/version/definition/snapshot reference, immutable same-version registration, successor content mismatch rejection | Deployed executable attestation remains a host and later-phase concern. |
| Unicode/confusable identity abuse | Non-ASCII, uppercase, whitespace, empty/repeated separators, and lookalikes reject without normalization | ASCII words may still be semantically similar; administrative review remains necessary. |
| Administrative publication abuse | Publication is documented as host-authorized only and inaccessible from `ToolProposal`; no global registry or implicit default exists | SecureToolKit Phase 2 does not authenticate the host administrator. A compromised host remains out of scope. |

## Structural guarantees

- `Scripts/check_phase1_structure.py` preserves Phase 1 authority and package boundaries.
- `Scripts/check_phase2_structure.py` checks Phase 2 public `Sendable` types, exact publication/lookup surface, non-public lookup-result construction, documentation, and absence of executable, callback, network, persistence, Apple-only, serialization, and extra product/dependency paths.
- XCTest covers deterministic behavior and negative input classes; source checks cover API properties that runtime assertions cannot honestly prove.
