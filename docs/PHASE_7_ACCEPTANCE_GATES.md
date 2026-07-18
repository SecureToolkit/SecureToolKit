# Phase 7 Swift Acceptance Gates

- Status: Normative engineering gates for the roadmap; no implementation
- Roadmap: [Phase 7 Implementation Roadmap](PHASE_7_IMPLEMENTATION_ROADMAP.md)
- Slices: [Phase 7 Implementation Slices](PHASE_7_IMPLEMENTATION_SLICES.md)
- Conformance requirements: [Phase 7 Conformance Requirements](PHASE_7_CONFORMANCE_REQUIREMENTS.md)

## 1. Gate semantics

A gate is binary: `PASS` or `FAIL`. Missing, skipped, unsupported, incomplete,
indeterminate, stale, or irreproducible evidence is `FAIL`. Operational
explanation cannot convert a failed gate into a pass.

Acceptance of one slice authorizes work on the next slice only. It is not a
Phase 7 conformance claim, production approval, or permission to consume or
execute anything.

## 2. Evidence identity gate G00

Before every slice, evidence MUST record:

- branch and exact HEAD;
- `RC0_FINAL_1`, `PROTOCOL_PHASE_1_6_FINAL`, and
  `PHASE_7_ARCHITECTURE_FINAL` tag objects and peeled commits;
- SHA-256 for every accepted Phase 7 and conformance document;
- Swift toolchain and operating system;
- complete Git status;
- complete discovered test inventory; and
- exact official corpus version and digest when the corpus is used.

Evidence from another commit, corpus digest, formatter state, or test inventory
does not satisfy the gate.

## 3. Build and formatting gate G01

The package description, clean debug build, normal tests, verbose tests, and
strict formatter lint MUST pass. `git diff --check` MUST pass. The package MUST
remain dependency-free unless a separately accepted contract changes that
constraint; Phase 7 itself authorizes no dependency.

Warnings involving concurrency safety, access control, unreachable validation,
or platform divergence fail this gate. Phase 7 immutable values MUST conform to
`Sendable`; value equality MUST be structural. An actor is not appropriate for
the pure Phase 7 core because it owns no mutable state.

## 4. Frozen semantic equivalence gate G02

The following MUST remain exactly unchanged:

- complete Phase 1–6 discovered test IDs and results;
- canonicalization-v1 positive bytes and negative rejection behavior;
- Phase 3 Schema limits and exact Tool Definition/Schema continuity;
- Phase 4 Host boundary, provenance, lineage, and attestation bindings;
- Phase 5 deterministic policy selection, precedence, obligations, and scope;
- Phase 6 Authorization representation, issuer behavior, Validation behavior,
  issue/expiry semantics, and non-consuming Host contract; and
- every accepted historical remediation regression.

For Slice S01, before/after observation equivalence is required for every
frozen fixture. Merely obtaining zero failures is insufficient if discovery,
stable reason, safe field, limit, or expected bytes changed.

## 5. Source-scope gate G03

The diff MUST contain only files authorized by the active slice. Accepted
specifications and the official fixture corpus are immutable inputs. A required
repair in another slice's file reopens that owning slice.

Production linkage MUST contain none of:

- test-only malformed construction;
- arbitrary public or package-wide controlled-artifact initializers;
- generic decoding into controlled artifacts;
- mutable setters, subclass hooks, unchecked copy factories, or public test
  bypasses;
- ambient clock reads or hidden global state;
- callbacks, endpoints, tool invocation, or executable payloads;
- persistence, replay storage, reservations, used flags, or atomic operations;
- networking, cryptography, signatures, MACs, trust stores, or key handling;
- audit production or persistence; or
- UI, dialogs, localization engines, or presentation rendering.

Automated search is necessary but not sufficient; reviewer inspection of the
production dependency graph is mandatory.

## 6. Controlled-construction gate G04

For every controlled artifact introduced through the active slice, the evidence
MUST identify:

1. its only production constructor transition;
2. every caller able to reach that transition;
3. required genuine Host authority inputs;
4. all fields and their controlling sources;
5. why Model, untrusted, artifact-derived, and memberwise paths cannot reach it;
6. the negative test proving unauthorized construction fails; and
7. the test-only path used for malformed fixtures and why production cannot
   link it.

Every field is immutable and exactly once. No controlled record has an extension
map or independently optional Phase 7 field. A constructor that can return a
partially initialized controlled artifact fails this gate.

## 7. Transition gate G05

Each slice MUST demonstrate exactly its declared transition with:

- every accepted input class;
- every rejected input class applicable at that point;
- exact success artifact and field equality;
- exact first stable failure, safe field, and public limit;
- no partial output;
- no alternate or reordered path; and
- no successor transition implemented early.

The only permitted coupled outputs are Eligibility from confirmation Validation
and Reference/Result from Authorization Validation. They are not separate
authority transitions.

## 8. Field and fixture coverage gate G06

For each artifact introduced by a slice, every field MUST have independently
discoverable `EQ`, `SUB`, `MUT`, `OMIT`, `DUP`, `ORD`, `BND`, `VER`, and `FC`
cases using the accepted naming rules. Aggregate tests do not substitute for a
field/family case.

Final Phase 7 closure requires:

- all 153 fields and all 1,377 field/family cases;
- all 234 additional named cases from the accepted matrix;
- all 40 invariants with at least one named negative test;
- all stable failure reasons;
- all version families and closed vocabulary tokens;
- all deterministic bounds and precedence combinations; and
- all frozen Phase 1–6 regressions and canonical vectors.

The fixture-ID manifest, not a broad numerical range, is authoritative. Every
mandatory ID MUST be discovered and executed. Parameterization is permitted
only when test reporting preserves each exact ID independently.

## 9. Equality and ordering gate G07

Tests MUST prove:

- complete recursive typed equality for every artifact;
- same-ID/different-content rejection at every identity-bearing layer;
- canonical-byte-only and semantic-equivalence substitution rejection;
- exact equality for repeated fields and their controlling values;
- ASCII normalization for controlled Capability and Resource sets;
- frozen ordering for reasons and obligations;
- exact response tuple ordering; and
- significant inherited list and transformation ordering.

Memory layout, declaration order, hash iteration order, display equality, or a
language-specific notion of equivalence cannot satisfy this gate.

## 10. Authority and independent-expectation gate G08

The implementation MUST reject:

- Model-originated evidence or authority lookalikes;
- Authentication Authority substituted for Confirmation Authority;
- missing or wrong fact-class Confirmation Authority;
- parallel Host boundaries with equal descriptive state;
- different Host domain or broader entitlement ceiling;
- wrong subject, tenant, session, or delegation;
- Validation expectations copied from the Artifact, Authorization, or final
  binding under validation; and
- caller-supplied expected final Consumption Binding.

Co-located roles succeed only with explicit distinct role evidence. Every trust
root and expectation is retained independently before validation.

## 11. Time and deterministic arithmetic gate G09

Every time is an explicit Host input in `0...4,102,444,800`. Tests MUST cover
every inclusive endpoint, exclusive endpoint, equality, order, minimum,
maximum, limit-plus-one, underflow, overflow, and intersected validity rule.

The gate specifically requires:

- Challenge duration 1 and 300 succeeds; 0 and 301 rejects;
- Confirmation duration 1 and 3,600 succeeds; 0 and 3,601 rejects;
- confirmation exactly at Challenge issuance succeeds and exactly at Challenge
  expiry rejects;
- Authorization and Confirmation issuance are inclusive and expiry exclusive;
- prospective issuance equals confirmation Validation time;
- a timely Artifact remains valid after Challenge expiry when every other bound
  remains live;
- Authorization does not outlive Confirmation or frozen inputs; and
- frozen maximum-evaluation-age equality succeeds while beyond-bound rejects.

No test waits for a protocol duration and no protocol path reads a clock.

## 12. Purity, non-circularity, and boundary gate G10

Confirmation Validation and Authorization Validation MUST produce identical
results over at least 100 equivalent fresh repetitions and under concurrent
invocation. Review and tests MUST prove no mutation, I/O, reservation,
first-use branch, Consumption, or Execution.

The artifact dependency graph MUST be acyclic. Challenge state contains no
post-response value; Artifact state contains no issued Authorization or final
binding; Phase 7 Authorization contains no final binding; and the final binding
is constructible only after Authorization.

Successful Artifact, Eligibility, Authorization, or Reference alone MUST have
no path to a protected side effect. The only output concerning Consumption is
the exact future binding and `atomicSingleUseRequired` Host contract.

## 13. Failure precedence and privacy gate G11

Every transition MUST stop at the first failure class in the accepted 13-class
order and, within a class, in the accepted declaration order. Structural hard
limits precede content inspection. Tests MUST combine failures to prove the
selected reason is not incidental.

A failure exposes only one closed reason, zero or one safe field, and the public
limit only when required. Sentinel tests MUST prove absence of raw prompts,
documents, tool output, raw arguments, credentials, secrets, rejected identifier
text, evidence payloads, display strings, stack traces, and free-form messages.

## 14. Compatibility and migration gate G12

Tests MUST prove:

- exact `v1` only for each typed family and no negotiation or fallback;
- Phase 6 artifacts remain governed only by frozen validators;
- Phase 6 Authorization cannot be wrapped or upgraded after issuance;
- Phase 7 Authorization is rejected by Phase 6 Validation;
- Phase 7 artifacts cannot be stripped, downgraded, rewritten, or reused for a
  renewal; and
- changed request, Decision, policy, scope, time, identity, replay, Consumption,
  presentation, Challenge, or Artifact requires a new Challenge and affirmative
  response.

No migration mechanism or portable artifact format may be introduced.

## 15. Public API and documentation gate G13

Every public Phase 7 declaration MUST document:

- whether it is evidence, expectation, or a pure transition;
- its exact authority limitations;
- all explicit time and Host obligations;
- that Validation is non-consuming;
- that Consumption and Execution remain outside the library; and
- a pseudocode usage example that preserves the 15-step lifecycle without
  suggesting UI, persistence, or Execution behavior.

Public initializers are permitted only for non-authoritative Host expectation or
request values explicitly allowed by the construction model. Controlled
artifacts require restricted construction. Documentation must not claim trusted
time, authenticity, replay prevention, revocation, atomicity, audit, or
production readiness.

## 16. Official Conformance Suite gate G14

The Swift adapter MUST use the exact active Board-owned corpus and produce a
report conforming to
[Conformance Report Format](CONFORMANCE_REPORT_FORMAT.md). The run MUST:

- validate corpus schemas, ordering, checksums, references, and digest first;
- execute every active mandatory `p1-6-v1` and `p7-v1` Fixture ID in ASCII
  order;
- route each source class through its correct native boundary;
- create distinct native opaque boundaries for distinct symbolic slots;
- compare complete semantic projections and frozen canonical bytes;
- preserve serial/parallel result identity;
- remain within every performance sanity budget; and
- report no prohibited side effect or privacy leak.

The overall status MUST be `PASS`, the claim MUST be `conforming`, and counts
MUST show zero failed, skipped, unsupported-version, incomplete-implementation,
or not-run fixtures. Swift performance need only meet absolute budgets; it need
not match another language's timing or memory layout.

Swift completion supplies one required interoperability report. It does not
claim tri-language compatibility until independent Rust and .NET reports and
all three pairwise comparisons exist.

## 17. Platform gate G15

The exact final HEAD and corpus digest MUST pass on Linux and macOS with Swift 6
toolchains supported by the project. Both runs MUST discover the same mandatory
test and fixture IDs and produce identical semantic observations.

A toolchain or platform difference is investigated as source, discovery,
fixture, compiler, or platform evidence before any change. Conditional skips,
weakened assertions, reordered security validation, or platform-specific
semantic branches fail this gate.

## 18. Slice-to-gate matrix

| Slice | Mandatory gates before acceptance |
|---|---|
| S00 | G00, G01, G02 |
| S01 | G00–G03, G05, G06 |
| S02 | G00–G07, G09, G11, G12 |
| S03 | G00–G08, G11–G13 |
| S04 | G00–G09, G11–G13 |
| S05 | G00–G07, G11–G13 |
| S06 | G00–G07, G09–G13 |
| S07 | G00–G08, G09, G11–G13 |
| S08 | G00–G09, G11–G13 |
| S09 | G00–G13 |
| S10 | G00–G13 |
| S11 | G00–G13 |
| S12 | G00–G13 |
| S13 | G00–G13 |
| S14 | G00–G13 |
| S15 | G00–G14 |
| S16 | G00–G15 |

Ranges are inclusive. A gate remains active in every later slice even when its
owning artifact was completed earlier.

## 19. Final acceptance record

The final Board record MUST contain:

1. exact source and accepted-document identities;
2. clean worktree or an enumerated reviewed implementation diff;
3. Linux and macOS package, build, format, test, and structural results;
4. exact frozen and Phase 7 test IDs, discovery count, execution count, and
   failures;
5. exact official corpus version, digest, fixture counts, and Swift report;
6. constructor-reachability inventory for every controlled artifact;
7. complete field/invariant/transition/version/boundary traceability;
8. privacy, purity, non-circularity, and prohibited-capability review;
9. proof that Phase 1–6 semantics and canonicalization v1 did not change; and
10. explicit statement that production prerequisites remain outside Phase 7.

Any missing item leaves the reference implementation incomplete. Final
acceptance means only that the Swift Phase 7 reference implementation conforms
to the accepted architecture, implementation contract, and official suite. It
does not approve deployment.
