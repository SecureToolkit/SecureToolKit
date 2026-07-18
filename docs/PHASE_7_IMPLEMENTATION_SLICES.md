# Phase 7 Swift Implementation Slices

- Status: Engineering decomposition; no implementation
- Roadmap: [Phase 7 Implementation Roadmap](PHASE_7_IMPLEMENTATION_ROADMAP.md)
- Contract: [Phase 7 Implementation Contract](PHASE_7_IMPLEMENTATION_CONTRACT.md)
- Test authority: [Phase 7 Test Matrix](PHASE_7_TEST_MATRIX.md)

## 1. Common definitions

**Protected set P** means `Package.swift`, every accepted specification, every
structural checker, every frozen test, and every production file present at
`RC0_FINAL_1`, except a file expressly named as required by the current slice.
It also includes every Phase 7 file assigned to a later transition. A slice's
“prohibited source files” entry incorporates P.

**Frozen regression gate F** means the complete Phase 1–6 suite, every accepted
historical security regression, exact XCTest discovery parity, and unchanged
canonicalization-v1 bytes all pass.

**Phase 7 local gate L** means every test introduced through the current slice
passes normally and verbosely, strict formatting passes, no test is skipped by
platform condition, and failures return no partial artifact.

Difficulty uses the closed planning scale `Low`, `Medium`, `High`, and
`Critical`. It is an engineering estimate, not permission to weaken a gate.

## 2. Slice S00 — Baseline evidence lock

- **Exact scope:** Record HEAD, frozen tag objects and peeled commits, accepted
  document hashes, test discovery count, canonicalization-vector digest, public
  API inventory, and production dependency inventory before implementation.
- **Required source files:** None. Evidence is generated outside production and
  is not committed as protocol state.
- **Prohibited source files:** Protected set P; all source and test files.
- **Protocol artifacts implemented:** None.
- **Transitions implemented:** None.
- **Required tests:** Execute the complete frozen Phase 1–6 suite twice; compare
  discovery, execution, outcome, and canonical bytes; run all existing
  structural checkers.
- **Completion gate:** A reproducible baseline record identifies exact inputs
  and every check is green before any edit.
- **Regression gate:** Establishes F; no baseline mismatch may be waived.
- **Conformance impact:** Establishes `p1-6-v1` reference evidence only; Phase 7
  remains `INCOMPLETE_IMPLEMENTATION`.
- **Estimated implementation difficulty:** Low.

## 3. Slice S01 — Shared frozen authorization checks

- **Exact scope:** Extract internal pure Phase 6 issuance/Validation checks for
  exact Host boundary, snapshots, request/tool/schema continuity, identity,
  policy re-evaluation, obligations, scope, freshness, lifetime, replay, and
  Consumption fields. Both existing Phase 6 paths must delegate without any
  observable change.
- **Required source files:**
  `Sources/SecureToolKitCore/AuthorizationChecks.swift` (new),
  `Sources/SecureToolKitCore/AuthorizationArtifacts.swift`, and
  `Sources/SecureToolKitCore/AuthorizationValidation.swift`; add
  `Tests/SecureToolKitTesting/AuthorizationCheckEquivalenceTests.swift`.
- **Prohibited source files:** Protected set P, especially
  `AuthorizationModel.swift`, `AuthorizationIdentifiers.swift`,
  `AuthorizationErrors.swift`, every Policy file, and every Phase 3–5 file.
- **Protocol artifacts implemented:** None; this is an equivalence-preserving
  internal prerequisite.
- **Transitions implemented:** None.
- **Required tests:** Every frozen issuance and Validation test; direct
  regression coverage for first-failure ordering, issue-time boundaries,
  same-ID substitutions, scope narrowing/broadening, and parallel Host boundary.
- **Completion gate:** Before/after Phase 6 observations are identical for every
  existing test and frozen fixture; the new helper is internal and pure.
- **Regression gate:** F plus source review proving no Phase 6 public signature,
  representation, reason, order, safe field, limit, or result changed.
- **Conformance impact:** Enables Phase 7 to repeat frozen checks without
  duplicating semantics; adds no Phase 7 conformance capability.
- **Estimated implementation difficulty:** Critical.

## 4. Slice S02 — Closed primitives and safe failure model

- **Exact scope:** Add all typed `v1` families, closed tokens, identifier
  families, deterministic limits, stable reasons, safe fields, and the exact
  failure variant. Enforce lower-token grammar and bounded explicit arithmetic.
- **Required source files:**
  `Sources/SecureToolKitCore/Phase7Versions.swift`,
  `Sources/SecureToolKitCore/Phase7Identifiers.swift`,
  `Sources/SecureToolKitCore/Phase7Limits.swift`,
  `Sources/SecureToolKitCore/Phase7Errors.swift`,
  `Tests/SecureToolKitTesting/Phase7Fixtures.swift`, and
  `Tests/SecureToolKitTesting/Phase7VersionIdentifierLimitTests.swift`.
- **Prohibited source files:** Protected set P; all controlled artifact and
  transition files remain absent.
- **Protocol artifacts implemented:** Typed versions, identifiers, vocabularies,
  limits, and Phase 7 Failure only.
- **Transitions implemented:** Primitive validation only; no lifecycle
  transition.
- **Required tests:** All 27 FAIL per-field cases; every version-family
  exact/cross-family/unknown case;
  identifier 1/64/0/65 and invalid-octet cases; every closed token; limits and
  arithmetic edges; failure presence rules and privacy leakage sentinels.
- **Completion gate:** All primitives are immutable `Sendable`; no fallback,
  coercion, unknown token, unsafe payload, or unbounded arithmetic is accepted.
- **Regression gate:** F and L.
- **Conformance impact:** Covers `P7-VERSION`, `P7-LIMIT`, identifier cases, and
  the stable-failure vocabulary, but no `p7-v1` claim.
- **Estimated implementation difficulty:** High.

## 5. Slice S03 — Confirmation Requirement derivation

- **Exact scope:** Implement controlled Requirement construction for exactly
  the two accepted policy trigger paths while retaining the original Decision.
- **Required source files:**
  `Sources/SecureToolKitCore/ConfirmationRequirement.swift` and
  `Tests/SecureToolKitTesting/ConfirmationRequirementTests.swift`; extend
  `Tests/SecureToolKitTesting/Phase7Fixtures.swift` only with Requirement inputs.
- **Prohibited source files:** Protected set P; all later Phase 7 files.
- **Protocol artifacts implemented:** Confirmation Requirement.
- **Transitions implemented:** `derive-requirement` only.
- **Required tests:** `P7-POS-001..002`, `P7-TRIGGER-001..011`, all 36 REQ
  per-field cases, Model-construction rejection, deny/indeterminate rejection,
  original-Decision mutation, and unsupported-obligation continuity.
- **Completion gate:** Exactly one controlled Requirement is returned for either
  accepted trigger; every other input returns one stable failure and no output.
- **Regression gate:** F and L; the Phase 6 issuer still rejects both
  confirmation paths exactly as frozen.
- **Conformance impact:** Completes `derive-requirement`, P7-I001–I004, and REQ
  field coverage.
- **Estimated implementation difficulty:** Medium.

## 6. Slice S04 — Prospective Authorization Binding

- **Exact scope:** Select and construct the exact prospective identity,
  generation, frozen binding, recomputed scope, lifetime, freshness, replay and
  Consumption inputs without constructing Authorization.
- **Required source files:**
  `Sources/SecureToolKitCore/ProspectiveAuthorization.swift` and
  `Tests/SecureToolKitTesting/ProspectiveAuthorizationTests.swift`; extend
  `Phase7Fixtures.swift` only with prospective inputs.
- **Prohibited source files:** Protected set P; Phase 6 representations and all
  presentation, Challenge, Artifact, issuer, and validator files.
- **Protocol artifacts implemented:** Prospective Authorization Binding.
- **Transitions implemented:** `construct-prospective-authorization` only.
- **Required tests:** `P7-POS-003`, all 108 PAB per-field cases,
  `P7-SCOPE-001..007`, prospective identity/generation/lifetime/freshness/replay/
  Consumption substitutions, exact frozen binding, and same-ID mutations.
- **Completion gate:** Construction independently repeats all applicable frozen
  checks, produces exact intersection-only scope, and cannot be treated as a
  Phase 6 or Phase 7 Authorization.
- **Regression gate:** F and L; Phase 6 public representations remain unchanged.
- **Conformance impact:** Completes the prospective transition and the
  pre-confirmation portion of P7-I014, I022, I023, I029, and I031.
- **Estimated implementation difficulty:** Critical.

## 7. Slice S05 — Controlled Presentation Facts

- **Exact scope:** Deterministically derive every accepted safe presentation
  field from the exact prospective binding and reviewed Tool metadata, including
  mandated ordering and collection bounds.
- **Required source files:**
  `Sources/SecureToolKitCore/ConfirmationPresentation.swift` and
  `Tests/SecureToolKitTesting/ConfirmationPresentationTests.swift`; extend
  `Phase7Fixtures.swift` only with presentation-fact expectations.
- **Prohibited source files:** Protected set P; no UI, adapter, localization,
  networking, raw-prompt, document, argument, or tool-output source file.
- **Protocol artifacts implemented:** Confirmation Presentation Facts.
- **Transitions implemented:** `derive-presentation-facts` only.
- **Required tests:** `P7-POS-005,014..015`, all 180 PF per-field cases,
  `P7-PRESENTATION-002..006,009`, collection limits/order, Model-label
  substitution, truncation, and privacy sentinels.
- **Completion gate:** Equal inputs derive exactly equal facts; prohibited raw
  content cannot enter any Phase 7-owned field.
- **Regression gate:** F and L; Tool Metadata and canonical request semantics are
  unchanged.
- **Conformance impact:** Completes the fact-derivation transition and P7-I015.
- **Estimated implementation difficulty:** High.

## 8. Slice S06 — Challenge Binding and Challenge

- **Exact scope:** Construct the complete pre-response Challenge Binding and
  Challenge after rechecking exact boundary, Decision, evaluation, prospective
  scope, identities, times, response tuple, and Presentation Facts.
- **Required source files:**
  `Sources/SecureToolKitCore/ConfirmationChallenge.swift` and
  `Tests/SecureToolKitTesting/ConfirmationChallengeTests.swift`; extend
  `Phase7Fixtures.swift` only with Challenge inputs.
- **Prohibited source files:** Protected set P; evidence, response, confirmation
  time/expiry, Artifact, Eligibility, Authorization, and final-binding files.
- **Protocol artifacts implemented:** Confirmation Challenge Binding and
  Confirmation Challenge.
- **Transitions implemented:** `construct-challenge` only.
- **Required tests:** `P7-POS-004`, all 81 CB and 18 CH per-field cases,
  Challenge identifier, 1/300/0/301-second boundaries, response-tuple ordering,
  aggregate/depth/node limits, post-response-field rejection, and
  same-ID/different-content substitution.
- **Completion gate:** One complete immutable pre-response Challenge is produced
  atomically; prohibited future state is structurally unreachable.
- **Regression gate:** F and L; exact prospective values and Presentation Facts
  are unchanged by construction.
- **Conformance impact:** Completes `construct-challenge` and P7-I009, I011,
  I018, I021, and Challenge portions of I014.
- **Estimated implementation difficulty:** High.

## 9. Slice S07 — Restricted Presentation Evidence

- **Exact scope:** Accept Host-supplied presentation claims only through a
  restricted construction path and verify exact Challenge, facts, subject,
  domain, explicit presentation time, completeness, and binary interaction.
- **Required source files:**
  `Sources/SecureToolKitCore/ConfirmationEvidence.swift` and
  `Tests/SecureToolKitTesting/ConfirmationEvidenceTests.swift`; extend
  `Phase7Fixtures.swift` only with presentation-evidence inputs.
- **Prohibited source files:** Protected set P; no UI, renderer, dialog,
  localization engine, callback, endpoint, or Model integration.
- **Protocol artifacts implemented:** Confirmation Presentation Evidence.
- **Transitions implemented:** `construct-presentation-evidence` only.
- **Required tests:** `P7-POS-006`, all 81 PE per-field cases,
  `P7-PRESENTATION-001..009`, wrong subject/domain/Challenge, time ordering,
  incomplete interaction, and restricted-constructor reachability.
- **Completion gate:** Only exact complete evidence is controlled; presentation
  claims grant no confirmation authority and contain no prohibited content.
- **Regression gate:** F and L; Challenge construction remains pure and
  presentation-independent.
- **Conformance impact:** Completes the presentation-evidence transition and
  P7-I016.
- **Estimated implementation difficulty:** High.

## 10. Slice S08 — Restricted Confirmation Authority Evidence

- **Exact scope:** Construct Confirmation Authority Evidence only from the
  genuine same-boundary, same-ceiling restricted Host role and exact subject,
  tenant, session, delegation, Challenge, presentation, response, and interval.
- **Required source files:** Extend
  `Sources/SecureToolKitCore/ConfirmationEvidence.swift` and
  `Tests/SecureToolKitTesting/ConfirmationEvidenceTests.swift`; extend
  `Phase7Fixtures.swift` only with authority-evidence inputs.
- **Prohibited source files:** Protected set P; Authentication Authority and Host
  boundary source files; no authority inference or descriptive-domain adapter.
- **Protocol artifacts implemented:** Confirmation Authority Evidence.
- **Transitions implemented:** `construct-authority-evidence` only.
- **Required tests:** All 135 AE per-field cases, `P7-AUTHORITY-001..013`,
  `P7-IDENTITY-001..006`, authentication substitution, co-location without role,
  parallel boundary, ceiling broadening, wrong fact class, and authority-time
  boundaries.
- **Completion gate:** Only genuine exact `confirmationAuthority` evidence can
  be constructed; model, authentication-only, parallel, missing, or expired
  inputs produce no evidence.
- **Regression gate:** F and L; Host boundary identity and frozen role semantics
  remain unchanged.
- **Conformance impact:** Completes the authority-evidence transition and
  P7-I005–I007.
- **Estimated implementation difficulty:** Critical.

## 11. Slice S09 — Affirmative Artifact

- **Exact scope:** Validate the exact Challenge, Presentation Evidence,
  Authority Evidence, explicit response, Confirmation identity, and times;
  construct Artifact Binding and Artifact atomically only for `affirmative`.
- **Required source files:**
  `Sources/SecureToolKitCore/ConfirmationArtifact.swift` and
  `Tests/SecureToolKitTesting/ConfirmationArtifactTests.swift`; extend
  `Phase7Fixtures.swift` only with Artifact inputs.
- **Prohibited source files:** Protected set P; Validation, Eligibility,
  Authorization, final binding, persistence, and decline-state storage files.
- **Protocol artifacts implemented:** Confirmation Artifact Binding and
  Confirmation Artifact.
- **Transitions implemented:** `construct-artifact` only.
- **Required tests:** `P7-POS-007`, all 72 AB and 18 AR per-field cases,
  `P7-RESPONSE-001..014`, `P7-TIME-001..015,023`, Artifact same-ID mutation,
  response/time duplication, prohibited issued/final fields, and no partial
  Artifact on decline or invalid state.
- **Completion gate:** Only an exact authenticated affirmative act produces one
  immutable Artifact; every other state produces one safe failure and no
  Artifact. Durable decline enforcement is documented solely as a Host duty.
- **Regression gate:** F and L; no mutable used/declined state or replay store is
  present.
- **Conformance impact:** Completes Artifact construction and P7-I008, I010,
  I017, I020, and the Artifact part of I014.
- **Estimated implementation difficulty:** Critical.

## 12. Slice S10 — Pure confirmation Validation and Eligibility

- **Exact scope:** Validate Challenge and Artifact against every independently
  retained Confirmation Validation Context expectation, genuine boundary, and
  explicit prospective issuance time; atomically return Eligibility on success.
  Eligibility is coupled because it is the transition's sole success value.
- **Required source files:**
  `Sources/SecureToolKitCore/ConfirmationValidation.swift` and
  `Tests/SecureToolKitTesting/ConfirmationValidationTests.swift`; extend
  `Phase7Fixtures.swift` only with independent Context and Eligibility values.
- **Prohibited source files:** Protected set P; issuer, Authorization,
  Consumption Binding, persistence, replay, clock, I/O, and Execution files.
- **Protocol artifacts implemented:** Confirmation Validation Context and
  Confirmed Issuance Eligibility.
- **Transitions implemented:** `validate-confirmation`; Eligibility production
  is its structurally necessary atomic success result.
- **Required tests:** `P7-POS-008,011,013`, all 108 CVC and 63 EL per-field
  cases, `P7-CONTEXT-001..004`, `P7-ELIGIBILITY-001..005`,
  `P7-TIME-016..019A,022,022A`, independent-expectation mutations, 100-repeat
  purity, concurrent purity, and Artifact-derived trust rejection.
- **Completion gate:** Equal explicit inputs always produce equal Eligibility;
  failure returns no partial result and no mutation, I/O, reservation, used
  flag, Consumption, or Execution occurs.
- **Regression gate:** F and L; Challenge expiry after a timely Artifact does
  not independently reject while all active bounds remain valid.
- **Conformance impact:** Completes `validate-confirmation`, P7-I019, I024–I026,
  and confirmation-context independence.
- **Estimated implementation difficulty:** Critical.

## 13. Slice S11 — Phase 7 Authorization construction

- **Exact scope:** Revalidate exact Eligibility and every original issuance
  input, repeat every frozen issuance check, re-evaluate policy, enforce every
  non-confirmation obligation, and construct the distinct Phase 7 Authorization
  and confirmation extension. Do not yet construct or return final issuance
  output.
- **Required source files:**
  `Sources/SecureToolKitCore/ConfirmedAuthorization.swift` and
  `Tests/SecureToolKitTesting/ConfirmedAuthorizationTests.swift`; extend
  `Phase7Fixtures.swift` only with Authorization inputs and expectations.
- **Prohibited source files:** Protected set P; frozen Phase 6 public types and
  issuer semantics, final-binding and Authorization-Validation files.
- **Protocol artifacts implemented:** Phase 7 Authorization Extension and Phase
  7 Authorization.
- **Transitions implemented:** Protocol lifecycle step 11, controlled Phase 7
  Authorization construction only.
- **Required tests:** All 36 EXT and 90 AUTH per-field cases,
  `P7-ISSUANCE-001..007`, `P7-OBLIGATION-001..007`, `P7-SCOPE-001..007`,
  prospective mutation, policy re-evaluation, every frozen binding mutation,
  renewal rejection, and Phase 6/7 representation separation.
- **Completion gate:** One exact Phase 7 Authorization can be constructed only
  after confirmed Eligibility and every frozen check; it contains no final
  Consumption Binding and is never accepted as Phase 6.
- **Regression gate:** F and L; compare shared-check traces between Phase 6 and
  Phase 7 paths and prove confirmation removes only the exact confirmation
  precondition.
- **Conformance impact:** Completes Authorization construction portions of
  P7-I003, I027–I030, I038, and I039. The official issuance transition remains
  incomplete until S12.
- **Estimated implementation difficulty:** Critical.

## 14. Slice S12 — Final binding and complete issuance output

- **Exact scope:** After the exact Phase 7 Authorization exists, construct the
  final non-circular Phase 7 Authorization Consumption Binding, verify every
  repeated field against its controller, and return the complete Issuance
  Output atomically.
- **Required source files:**
  `Sources/SecureToolKitCore/ConfirmedAuthorizationConsumption.swift`, extend
  `Sources/SecureToolKitCore/ConfirmedAuthorization.swift`, and
  `Tests/SecureToolKitTesting/ConfirmedAuthorizationConsumptionTests.swift`;
  extend `Phase7Fixtures.swift` only with binding/output expectations.
- **Prohibited source files:** Protected set P; Phase 6 Consumption Binding,
  Authorization Validation, any store, atomic operation, or Executor.
- **Protocol artifacts implemented:** Final Phase 7 Authorization Consumption
  Binding and Phase 7 Issuance Output.
- **Transitions implemented:** `construct-consumption-binding` only; it closes
  the externally complete confirmed-issuance output without performing
  Consumption.
- **Required tests:** `P7-POS-009`, all 90 FCB and 27 IO per-field cases,
  `P7-NONCIRCULAR-001..007`, `P7-CONSUMPTION-BINDING-001..006`, premature
  construction, each repeated-field mismatch, DAG inspection, and 3,024-node
  maximum.
- **Completion gate:** Authorization precedes binding; the graph is acyclic;
  one exact output or no output is returned; no store or side effect exists.
- **Regression gate:** F and L; Phase 6 binding bytes/structure and Phase 7
  Authorization content remain unchanged.
- **Conformance impact:** Completes issuance, P7-I011–I013, I032, and the future
  atomic Consumption key evidence.
- **Estimated implementation difficulty:** Critical.

## 15. Slice S13 — Pure Phase 7 Authorization Validation

- **Exact scope:** Validate Authorization and submitted final binding against
  independent Phase 6 and Phase 7 expectations, genuine retained boundary, and
  explicit time; repeat frozen Validation, re-evaluate policy, reconstruct the
  final binding, and atomically return Reference/Result.
- **Required source files:**
  `Sources/SecureToolKitCore/ConfirmedAuthorizationValidation.swift` and
  `Tests/SecureToolKitTesting/ConfirmedAuthorizationValidationTests.swift`;
  extend `Phase7Fixtures.swift` only with independent Validation Context and
  result expectations.
- **Prohibited source files:** Protected set P; Phase 6 validator semantics,
  expected-final-binding input, persistence, Consumption, clock, I/O, and
  Execution.
- **Protocol artifacts implemented:** Phase 7 Authorization Validation Context,
  Authorization Reference, and Validation Result.
- **Transitions implemented:** `validate-authorization`; Reference and Result
  are its structurally necessary atomic success/failure representation.
- **Required tests:** `P7-POS-010,012`, all 108 AVC, 63 REF, and 36 VR per-field
  cases, `P7-CONTEXT-005..007`, all final-binding mutations, live/expired
  boundaries, 100 repeats, concurrency, independent reconstruction, and no
  consumption or execution implication.
- **Completion gate:** Validation is pure, deterministic, repeatable, and
  non-consuming; a successful Reference carries the exact reconstructed binding
  and mandatory Host contract but grants no executable authority.
- **Regression gate:** F and L; every frozen Phase 6 Validation test and reason
  remains identical.
- **Conformance impact:** Completes Authorization Validation, P7-I024, I025,
  I032–I034, and the complete semantic lifecycle.
- **Estimated implementation difficulty:** Critical.

## 16. Slice S14 — Exhaustive security and structural closure

- **Exact scope:** Materialize every remaining per-field family and named case,
  deterministic precedence combination, privacy sentinel, performance boundary,
  compatibility case, and constructor-reachability assertion. Add structural
  enforcement against excluded facilities and uncontrolled constructors.
- **Required source files:**
  `Tests/SecureToolKitTesting/Phase7MalformedFixtures.swift`,
  `Tests/SecureToolKitTesting/Phase7FailurePrecedenceTests.swift`,
  `Tests/SecureToolKitTesting/Phase7PurityBoundaryTests.swift`,
  all listed Phase 7 test files for missing matrix cases, and
  `Scripts/check_phase7_structure.py` (new). Production files may change only
  to repair a demonstrated contract defect with a named negative regression.
- **Prohibited source files:** Protected set P otherwise; `Package.swift`, all
  accepted docs, frozen tests/checkers, and the official corpus.
- **Protocol artifacts implemented:** None beyond repairs to already assigned
  artifacts.
- **Transitions implemented:** None; exhaustive observation of all transitions.
- **Required tests:** All 1,377 field/family cases, all 234 accepted named cases,
  P7-I001–I040 negative traceability, every stable reason, precedence,
  structural limit, privacy, purity, boundary, compatibility, and regression
  case.
- **Completion gate:** Exact discovery inventory proves every required ID is
  present and passing; no malformed helper is reachable from production.
- **Regression gate:** F and complete L; structural checker rejects removal of
  any controlled-constructor, independence, purity, or prohibited-capability
  safeguard.
- **Conformance impact:** Makes the Swift `p7-v1` semantic implementation locally
  complete; official corpus execution remains S15.
- **Estimated implementation difficulty:** Critical.

## 17. Slice S15 — Official Swift conformance adapter

- **Exact scope:** Map the immutable Board-owned neutral fixture corpus to
  native Swift source classes, execute exactly one transition, produce the
  exact observation/report records, and compare against Board references. The
  adapter is test-only and non-authoritative.
- **Required source files:**
  `Tests/SecureToolKitTesting/Phase7ConformanceAdapterTests.swift`; additive
  `Package.swift` changes are permitted only if required to expose the
  Board-owned corpus as read-only test resources. No production target or
  product may be added for the adapter.
- **Prohibited source files:** Protected set P; all production source unless a
  named conformance failure proves a genuine defect; every file beneath the
  Board-owned `ConformanceSuite/` corpus is immutable.
- **Protocol artifacts implemented:** None; adapter/report values are test
  evidence, not protocol artifacts.
- **Transitions implemented:** None; the adapter invokes all existing
  transitions without alternative paths.
- **Required tests:** Corpus/schema/digest validation, every active fixture in
  ASCII ID order, source-class routing, symbolic Host-boundary mapping,
  complete semantic projection, exact report aggregation, serial/parallel
  determinism, and canonicalization-v1 byte comparison.
- **Completion gate:** One structurally valid Swift report has overall `PASS`,
  selects every mandatory fixture, and contains zero FAIL, SKIPPED,
  UNSUPPORTED_VERSION, or INCOMPLETE_IMPLEMENTATION results.
- **Regression gate:** F, complete L, and immutable corpus digest verification.
- **Conformance impact:** Establishes the Swift side of the complete Conformance
  Suite and creates evidence for later Swift/Rust/.NET comparison; it does not
  privilege Swift output.
- **Estimated implementation difficulty:** Critical.

## 18. Slice S16 — Reference implementation closure

- **Exact scope:** Perform final dual-platform validation, API documentation and
  usage-example review, constructor reachability, dependency inspection,
  conformance traceability, and release-evidence reconciliation. Apply no new
  semantics.
- **Required source files:** None unless validation exposes a genuine defect;
  any repair reopens its owning slice and reruns all subsequent gates.
- **Prohibited source files:** Protected set P; accepted specifications,
  Board-owned corpus, and frozen artifacts remain immutable.
- **Protocol artifacts implemented:** None.
- **Transitions implemented:** None.
- **Required tests:** Clean Linux and macOS runs of the frozen suite, complete
  Phase 7 suite, complete official Conformance Suite, strict formatting,
  structural checks, documentation links, and exact test discovery parity.
- **Completion gate:** Every gate in
  [Phase 7 Acceptance Gates](PHASE_7_ACCEPTANCE_GATES.md) passes with truthful
  evidence and zero unresolved discrepancy.
- **Regression gate:** F and the entire Phase 7/conformance inventory.
- **Conformance impact:** Final Swift report is complete and eligible for
  independent cross-language comparison. Production readiness is not claimed.
- **Estimated implementation difficulty:** High.

## 19. Slice ordering rule

Slices are accepted strictly in order. A later slice may prepare fixtures for
an earlier controlled predecessor, but it MUST obtain that predecessor through
the earlier production transition. No slice may bypass, collapse, reorder, or
retroactively reinterpret the protocol lifecycle.
