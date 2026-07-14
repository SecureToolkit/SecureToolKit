# Phase 1 Invariant Test Matrix

Phase 1 supplies type and repository structure only. “Structurally supported” means the skeleton avoids precluding the invariant; it does not mean the invariant's runtime guarantee is implemented.

| Invariant | Phase 1 status | Evidence or deferral |
|---|---|---|
| INV-001 Models never authorize | Structurally supported | `ToolProposal` is documented untrusted; authority-bearing shells have no public initializer; `testPolicyOutcomeIsOnlyNonAuthoritativeEvidence`; structural checker rejects decision-to-authorization construction. Full enforcement: Phases 5–6. |
| INV-002 Authorization originates in authenticated host context | Structurally supported | `SecurityContext` and `UserIntentEnvelope` cannot be publicly constructed. Host attestation: Phase 4; issuance: Phase 6. |
| INV-003 Missing policy is denial | Deferred to Phase 5 | No policy loader or evaluator exists. |
| INV-004 Policy evaluation is deterministic | Deferred to Phase 5 | No policy evaluation exists. Swift 6 values support immutable inputs only. |
| INV-005 Unknown content fails closed | Deferred to Phase 3 | No decoder, schema, enum decoding, or canonicalization exists. |
| INV-006 Approval binds to canonical arguments | Deferred to Phases 3 and 7 | No canonical arguments or approval response exists; `ApprovalChallenge` is non-constructible. |
| INV-007 Authorization binds to the exact request | Deferred to Phase 6 | `Authorization` is non-constructible and has no issuance or verification behavior. |
| INV-008 Provenance defaults to untrusted | Structurally supported | `TrustClass` exposes only `unknown` and `untrusted`; `testUnknownTrustRemainsExplicitAndConservative`; structural checker verifies no trusted case. Verification: Phase 4. |
| INV-009 Authorization expires | Deferred to Phase 6 | No clock, time semantics, issuance, or verification exists. |
| INV-010 Approval and authorization are single use | Deferred to Phases 6–7 | No consumption, persistence, challenge response, or idempotency behavior exists. |
| INV-011 Execution requires a valid authorization artifact | Structurally supported | No executor target/API exists; `Authorization` cannot be publicly constructed. Verification and executor conformance: Phases 6 and 9. |
| INV-012 Execution remains outside SecureToolKit | Covered in Phase 1 | `Scripts/check_phase1_structure.py` rejects executable targets, execution APIs, and executable closure signatures. Manifest exposes one library product only. |
| INV-013 Capabilities cannot escalate | Structurally supported | `Capability` explicitly grants nothing and contains no union/intersection logic. Definition rules: Phase 2; enforcement: Phase 5. |
| INV-014 Tool identity is unambiguous and version-bound | Structurally supported | Nominal `ToolID`, `ToolVersion`, and `ToolDefinitionID` are distinct; `testNominalIdentifiersHaveIndependentValueSemantics`. Registry behavior: Phase 2. |
| INV-015 Audit events are tamper-evident | Deferred to Phase 8 | `AuditEvent` is non-constructible; no integrity link or sink exists. |
| INV-016 Audit minimizes sensitive content | Structurally supported | The `AuditEvent` shell stores only an identifier and is non-constructible. Redaction/event behavior: Phase 8. |
| INV-017 Required security facilities never silently downgrade | Deferred to the implementing phases | No security facility, fallback path, or runtime engine exists in Phase 1. Each later phase must add dependency-failure negative tests. |

## Phase 1 structural guarantees

`Scripts/check_phase1_structure.py` is the authoritative CI check for manifest/source properties that weak runtime assertions cannot prove. XCTest covers value semantics, conservative trust representation, proposal representation, non-authoritative policy outcomes, and `Sendable` compilation. Negative compilation fixtures are not added because maintaining expected compiler failures as ordinary test targets would make the package itself fail to build.
