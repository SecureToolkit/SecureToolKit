# Roadmap

> Current work is RC0.2 remediation within Phases 1–6. Phase 7 has not begun.
> The 372-test number in older sections is the historical RC0.1 baseline, not an
> RC0.2 validation claim. RC0.2 validation and macOS validation remain pending.

Each phase requires explicit approval. Scope does not roll forward automatically. Before a phase is declared complete, all public APIs introduced in that phase must be documented with usage examples, every applicable security invariant must have negative tests, and the complete suite must pass.

## RC0.1 security remediation

RC0.1 repairs accepted findings F-01 through F-06 without beginning Phase 7.
It adds exact schema/tool continuity, reviewed argument-derived resources,
authenticated host capability/resource ceilings, an opaque host capability
boundary, and fail-closed collection predicates. The resulting baselines are 90
Phase 1–3 tests, 178 Phase 1–4 tests, 265 Phase 1–5 tests, and 372 total tests.
On 2026-07-16, package description, build, normal and verbose tests, strict
formatter lint, and Phase 1–6 structural checks passed under Swift 6.0.3 in the
official Ubuntu container. macOS validation remains required; earlier phase
validation counts below remain historical evidence only.

## Phase 0 — Architecture

**Scope:** Repository contract, vocabulary, trust boundaries, threat model, invariants, API philosophy, roadmap, and ADRs.

**Exit criteria:** Documents are mutually consistent; execution is outside the boundary; open questions and risks are explicit; manifest has no products, targets, or dependencies; no runtime code exists.

## Phase 1 — Package skeleton

**Scope:** Select supported Swift/platform baselines and module boundaries; add compilable public type shells, typed identifiers, documentation, strict-concurrency settings, test harness, lint/format/CI decisions, and invariant-to-test traceability. No authorization behavior.

**Exit criteria:** Clean build and complete tests on supported platforms; every public shell is documented; no executable closure/tool endpoint enters core; unresolved algorithm and policy choices remain unimplemented.

**Implementation status:** The skeleton, tests, CI configuration, decisions, and traceability matrix are present. CI execution is required before the phase can be declared validated on supported platforms.

## Phase 2 — Tool Registry

**Scope:** Immutable `ToolDefinition`, identity/version rules, metadata classification, capability declarations, registry snapshots, authorized publication interface, duplicate/confusable/collision rejection, and retirement semantics.

**Exit criteria:** Deterministic lookup; exact version binding; concurrency-safe snapshot behavior; negative tests for ambiguity, unknown versions, collisions, stale definitions, and capability/metadata misuse.

**Implementation status:** The strict identities, immutable definitions/snapshots, lifecycle, all-or-nothing publication, exact lookup, limits, tests, structural checks, ADRs, and traceability are implemented. A supported Swift 6 build, complete test run, and formatting validation are required before Phase 2 is declared complete.

The exact Phase 2 contract is recorded in [PHASE_2_DECISIONS.md](PHASE_2_DECISIONS.md) and ADR-0012 through ADR-0015.

## Phase 3 — Schema Validation

**Scope:** Choose and ADR the supported typed schema subset and canonical security representation; implement bounded validation of host-parsed values and `CanonicalRequest` without parsing, coercion, or normalization.

**Exit criteria:** Unknown and duplicate fields reject; host-parser contract and canonicalization conformance vectors exist; locale/order/numeric/Unicode ambiguity and resource limits have negative tests; canonical bytes are reusable by host verification.

**Implementation status:** The closed schema/value model, exact definition binding, pure validation, canonical representation version 1, limits, 88 Phase 1–3 tests, structural checker, ADRs, and traceability are implemented. The fixed canonical byte vector passes in the complete 170-test suite under Swift 6.0.3 in the official Ubuntu container. macOS CI validation remains separate.

The exact Phase 3 contract is recorded in [PHASE_3_DECISIONS.md](PHASE_3_DECISIONS.md) and ADR-0016 through ADR-0019.

## Phase 4 — Intent Binding

**Scope:** `UserIntentEnvelope`, `Provenance`, `Influence`, `TrustClass`, and `SecurityContext` validation/binding; host attestation boundaries; freshness and renewal rules.

**Exit criteria:** Model content cannot synthesize trusted facts; missing provenance is untrusted; subject/tenant/scope/freshness mismatch tests pass; influence-loss behavior is documented.

**Implementation status:** Controlled host authority/attestation validation,
`SecurityContext`, exact/bounded structured intent, conservative provenance,
boundary-local influence completeness, explicit freshness/renewal, and complete
`EvaluationInput` binding are implemented. On 2026-07-15, package description,
build, 170 normal and verbose tests, strict formatter lint, and Phase 1–4
structural checks passed with Swift 6.0.3 in the official Ubuntu container.
macOS CI validation remains pending and must not be inferred from this Linux run.

The exact Phase 4 contract is recorded in
[PHASE_4_DECISIONS.md](PHASE_4_DECISIONS.md) and ADR-0020 through ADR-0024.

## Phase 5 — Policy Engine

**Scope:** Adopt a bounded versioned policy representation; deterministic evaluation; deny/confirmation/allow outcomes; reason codes; obligations; policy snapshot administration contract.

**Exit criteria:** Missing/unknown/invalid policy denies; determinism corpus passes across supported platforms; no semantic model result can allow; complexity/resource bounds and policy migration are documented.

**Implementation status:** The bounded typed policy model, immutable exact-version
snapshots, full-rule deterministic evaluator, fail-closed precedence, stable
reasons, inert obligations, constrained scope evidence, tests, ADRs, and structural
checker are implemented. On 2026-07-15, package description, build, 256 normal and
verbose XCTest methods, strict formatter lint, and Phase 1–5 structural checks
passed with Swift 6.0.3 in the official Ubuntu container. macOS validation remains
pending and must not be inferred from this Linux run.

The exact Phase 5 contract is recorded in
[PHASE_5_DECISIONS.md](PHASE_5_DECISIONS.md) and ADR-0025 through ADR-0029.

## Phase 6 — Authorization

**Scope:** Implement an in-memory structural artifact, controlled issuance and
validation contracts, exact full-value bindings, explicit expiry, capability and
resource intersection, replay/consumption identity, and a declarative atomic
single-use host contract. Protection, trusted time, and actual consumption remain
outside Phase 6.

**Exit criteria:** Controlled construction; exact mutation rejection; deterministic
scope and lifetime tests; explicit replay limitations; structural prohibition of
storage, clock, cryptography, confirmation, and execution; complete supported
platform validation.

**Implementation status:** Controlled immutable authorization artifacts, exact
issuance/validation, intersection-only scope, explicit-time bounded lifetime,
replay/consumption identities, a single-use host contract, 107 Phase 6 negative
and contract tests, ADRs, example, and structural checker are present. On
2026-07-15, package description, build, 361 normal and verbose XCTest methods,
strict formatter lint, and Phase 1–6 structural checks passed with Swift 6.0.3 in
the official Ubuntu container. macOS validation remains pending and must not be
inferred from this Linux run.

The exact Phase 6 contract is recorded in
[PHASE_6_DECISIONS.md](PHASE_6_DECISIONS.md), ADR-0030 through ADR-0035, and
[RC0_1_SECURITY_REMEDIATION.md](RC0_1_SECURITY_REMEDIATION.md).

## Phase 7 — Confirmation

**Scope:** `ApprovalChallenge`, safe display model, host adapter protocols, authenticated response binding, expiry, cancellation, and single-use handling. No library-owned UI or Face ID implementation.

**Exit criteria:** Mutation/display-confusion/replay/subject-swap tests; inaccessible/unavailable confirmation fails closed; platform adapters remain separately scoped future work.

## Phase 8 — Audit

**Scope:** Versioned privacy-minimized `AuditEvent`, event sequencing, tamper-evidence design, sink protocol, redaction/classification rules, failure behavior, and external anchoring guidance.

**Exit criteria:** Mutation/reorder/insertion/gap tests; secret/raw-prompt leakage tests; truncation guarantees and host durability responsibilities documented; required-sink failure never silently downgrades.

## Phase 9 — Demo

**Scope:** Separate host-owned reference application showing registry/policy provisioning, proposal assessment, confirmation adapter, authorization verification/atomic consumption, and a harmless non-production executor.

**Exit criteria:** Trust boundaries are visible in code/module graph; attacks from the threat model are demonstrated as rejected; demo cannot be mistaken for production configuration.

## Phase 10 — Release

**Scope:** Independent security review, API compatibility review, platform CI matrix, fuzzing strategy, performance/resource limits, supply-chain controls, license, security disclosure process, release signing, and operational documentation.

**Exit criteria:** Review findings resolved or explicitly accepted; all tests and docs pass; public API and supported versions declared; reproducible release process and security contact published.

## Phase 1 decisions

The toolchain/platform baseline, module boundary, serialization policy, CI/formatting policy, and Apache-2.0 license are recorded in [PHASE_1_DECISIONS.md](PHASE_1_DECISIONS.md) and ADR-0007 through ADR-0011.

The private security contact and code-of-conduct choice remain release-governance blockers. Cryptographic format, replay/consumption storage, trusted time, confirmation, audit, and adapters remain deliberately deferred to separately approved work.
