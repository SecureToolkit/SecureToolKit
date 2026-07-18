# Phase 7 Swift Reference Implementation Roadmap

- Status: Engineering plan; implementation not started
- Language and toolchain: Swift 6, Swift Package Manager
- Frozen implementation baseline: `RC0_FINAL_1`
- Frozen protocol: `PROTOCOL_PHASE_1_6_FINAL`
- Accepted architecture: `PHASE_7_ARCHITECTURE_FINAL`
- Accepted contract: [Phase 7 Implementation Contract](PHASE_7_IMPLEMENTATION_CONTRACT.md)
- Governing suite: [SecureToolKit Conformance Suite](CONFORMANCE_SUITE.md)

## 1. Mission and authority

This roadmap sequences the Swift Phase 7 reference implementation. It makes no
protocol decision and changes no accepted specification. If an engineering task
cannot be completed without choosing behavior absent from the accepted
documents, that slice stops as blocked and returns the question to the protocol
owner.

The implementation remains a deterministic, platform-neutral library. Human
confirmation is controlled evidence. It is not Authorization, Validation,
Consumption, or Execution. The Host continues to own authentication,
presentation, atomic Consumption, and Execution.

## 2. Program rules

Every slice MUST:

1. begin from a green frozen Phase 1–6 suite;
2. implement only its declared transition or structural prerequisite;
3. use immutable `Sendable` value types and explicit inputs;
4. keep controlled constructors inaccessible to arbitrary production callers;
5. return no partial controlled artifact on failure;
6. preserve the contract's validation precedence and stable safe failures;
7. add every required positive, negative, boundary, mutation, and privacy test;
8. run all earlier slice tests and frozen regressions before acceptance; and
9. leave excluded facilities absent.

No slice may add ambient time, hidden global state, generic decoding into a
controlled artifact, a model call, UI, networking, persistence, cryptography,
audit behavior, Consumption, an Executor, or a protected side effect.

## 3. Planned source topology

The following paths are the complete planned production surface for Phase 7:

```text
Sources/SecureToolKitCore/
  AuthorizationChecks.swift
  Phase7Versions.swift
  Phase7Identifiers.swift
  Phase7Errors.swift
  Phase7Limits.swift
  ConfirmationRequirement.swift
  ProspectiveAuthorization.swift
  ConfirmationPresentation.swift
  ConfirmationChallenge.swift
  ConfirmationEvidence.swift
  ConfirmationArtifact.swift
  ConfirmationValidation.swift
  ConfirmedAuthorization.swift
  ConfirmedAuthorizationConsumption.swift
  ConfirmedAuthorizationValidation.swift
```

`AuthorizationChecks.swift` is an internal, behavior-preserving extraction of
frozen checks already performed by the Phase 6 issuer and validator. It MUST
not add a new public API or alter the Phase 6 order, reason, safe field, limit,
boundary, or outcome. Phase 7 calls the same internal checks instead of copying
or approximating them.

The planned test topology is:

```text
Tests/SecureToolKitTesting/
  AuthorizationCheckEquivalenceTests.swift
  Phase7Fixtures.swift
  Phase7MalformedFixtures.swift
  Phase7VersionIdentifierLimitTests.swift
  ConfirmationRequirementTests.swift
  ProspectiveAuthorizationTests.swift
  ConfirmationPresentationTests.swift
  ConfirmationChallengeTests.swift
  ConfirmationEvidenceTests.swift
  ConfirmationArtifactTests.swift
  ConfirmationValidationTests.swift
  ConfirmedAuthorizationTests.swift
  ConfirmedAuthorizationConsumptionTests.swift
  ConfirmedAuthorizationValidationTests.swift
  Phase7FailurePrecedenceTests.swift
  Phase7PurityBoundaryTests.swift
  Phase7ConformanceAdapterTests.swift
```

`Phase7MalformedFixtures.swift` MUST compile only in the test target. Production
source MUST contain no public test bypass, occurrence-preserving decoder, or
unchecked controlled-artifact factory.

## 4. Protected baseline

Unless a slice explicitly lists an existing file as required, every file that
exists under `Sources/SecureToolKitCore/` at `RC0_FINAL_1` is prohibited from
modification. In particular, these frozen semantic surfaces remain protected:

- `CanonicalRequest.swift` and every Phase 3 Schema file;
- `EvaluationInput.swift`, `HostAttestations.swift`,
  `HostCapabilityBoundary.swift`, and every Phase 4 lineage file;
- every `Policy*.swift` file;
- `AuthorizationModel.swift`, `AuthorizationIdentifiers.swift`, and
  `AuthorizationErrors.swift`; and
- the Phase 6 public representations and behaviors in
  `AuthorizationArtifacts.swift` and `AuthorizationValidation.swift`, except
  for the explicitly gated shared-check extraction in Slice S01.

`Package.swift`, all accepted documentation, all structural checkers, and all
frozen tests are prohibited unless a later slice explicitly authorizes an
additive test-target-only change. No accepted protocol document is ever an
implementation work item.

## 5. Dependency graph

```text
S00 baseline evidence
  -> S01 shared frozen checks
  -> S02 versions, identifiers, limits, failures, controlled shells
  -> S03 Requirement derivation
  -> S04 Prospective Authorization Binding
  -> S05 Presentation Facts
  -> S06 Challenge Binding and Challenge
  -> S07 Presentation Evidence
  -> S08 Confirmation Authority Evidence
  -> S09 Artifact Binding and Artifact
  -> S10 pure confirmation Validation and Eligibility
  -> S11 Phase 7 Authorization construction
  -> S12 final Consumption Binding and Issuance Output
  -> S13 pure Phase 7 Authorization Validation and Reference/Result
  -> S14 exhaustive matrix and failure precedence
  -> S15 official conformance adapter and differential evidence
  -> S16 release-candidate closure
```

Slices S03 through S13 follow protocol order. S10 couples Eligibility to
confirmation Validation because Eligibility is that validator's sole atomic
success output. S13 couples Reference and Validation Result to Authorization
Validation for the same reason. No other slice implements more than one
protocol transition.

## 6. Milestones

### Milestone A — Frozen-core reuse

S00–S02 establish evidence, factor shared Phase 6 checks without semantic
change, and add closed Phase 7 primitives. Gate A requires the complete frozen
suite to produce the identical test count and results, and the
canonicalization-v1 vectors to remain byte-identical.

### Milestone B — Confirmation evidence lifecycle

S03–S10 implement Requirement through pure confirmation Validation. Gate B
requires exact affirmative and negative lifecycle coverage, pure repeatability,
independent expectations, authority/domain continuity, presentation integrity,
and all Challenge/Confirmation time boundaries.

### Milestone C — Confirmed Authorization lifecycle

S11–S13 implement the distinct Phase 7 Authorization, final non-circular
Consumption Binding, and pure independent Validation. Gate C requires all
frozen issuance and Validation checks to be repeated, exact prospective
continuity, independent final-binding reconstruction, and no Phase 6 artifact
reinterpretation.

### Milestone D — Conformance closure

S14–S16 complete all 1,377 per-field cases, every named Phase 7 case, all frozen
regressions, the Swift conformance adapter, reports, and final traceability.
Gate D requires no skipped, unsupported, incomplete, or failed mandatory
fixture and no excluded facility in the production dependency graph.

## 7. Validation cadence

At every slice boundary the implementation team runs:

- `swift format` in write mode over the manifest, sources, and tests;
- `swift package describe`;
- a clean debug build;
- the complete normal and verbose XCTest suite;
- strict formatter lint;
- every Phase 1–7 structural checker available at that slice;
- `git diff --check`;
- public API documentation inventory;
- constructor-reachability review; and
- prohibited-capability search.

Platform-neutral slices require Linux and macOS validation before final closure.
Platform differences MUST NOT be hidden with conditional skips.

## 8. Conformance progression

Conformance is all-or-nothing at program completion. Interim reports MUST use
`INCOMPLETE_IMPLEMENTATION` for transitions not yet present; they MUST never
claim a partial Phase 7 profile. Each slice nevertheless adds its fixture IDs
to the traceability inventory so missing field families or invariants are
visible immediately.

The Swift adapter maps official neutral fixtures to native construction paths;
it does not repair inputs, infer state, construct positive artifacts through
the malformed harness, or consult expected results before invocation. Swift
output does not override the language-independent reference result.

## 9. Stop conditions

Implementation stops and returns to the protocol owner if any slice discovers:

- an absent field, ordering, equality, version, limit, or failure rule;
- two accepted documents requiring different observable behavior;
- a need to modify canonicalization v1 or frozen Phase 1–6 semantics;
- a need for a protocol wire format or generic decoder;
- a need for trusted time, cryptography, persistence, networking, audit,
  Consumption, or Execution; or
- an inability to isolate malformed-fixture construction from production
  linkage.

Tests MUST NOT be weakened and failures MUST NOT be normalized away to advance
the schedule.

## 10. Required final state

The final state contains a fully documented Swift 6 implementation of every
Phase 7 v1 controlled artifact and transition, no excluded facility, unchanged
frozen semantics, complete constructor-reachability evidence, and a valid Swift
conformance report over the exact official corpus.

The program terminates only when the frozen Phase 1–6 suite, the complete Phase
7 suite, and the complete Conformance Suite all pass without skips or semantic
exceptions.

Swift Phase 7 Reference Implementation Complete
