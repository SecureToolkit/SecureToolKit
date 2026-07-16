# RC0.2 Security Remediation

## Status and precedence

RC0.2 repairs Phase 1–6 protocol composition before Phase 7. ADR-0036 through
ADR-0041 and this accepted remediation supersede contradictory older prose.
RC0.2 is not production-ready and implements no confirmation, execution,
persistence, replay store, atomic consumption, networking, hashing,
cryptography, trusted clock, revocation, or audit sink.

## Consolidated review matrix

| Review A | Review B | Review C | RC0.2 | Repair | Named regression evidence | Residual risk | Status |
|---|---|---|---|---|---|---|---|
| F-01 | FM-03 | C-05 | R2-01 | Independent expected `AuthorizationID` in validation context | `testExpectedAuthorizationIDRejectsCrossAuthorizationSubstitution` | IDs are not authentic, unique, reserved, or consumed | Resolved |
| — | FM-01 | C-03 | R2-02 | Independent boundary required before policy rules | `testMixedBoundaryPolicyEvaluationRejectsBeforeRules`, `testSameBoundaryPolicyEvaluationSucceeds` | Same-process boundary possession is privileged | Resolved |
| — | FM-02 | C-10 | R2-03 | Exact empty resource sets compose end to end | `testResourceFreeRequestCompletesAuthorizationProtocol`, `testEmptyResourceScopeIsNotWildcard` | Incorrect schema resource classification remains a host-review risk | Resolved |
| — | — | C-01, C-14 | R2-04 | Controlled privacy-safe proposal assessment retained through authorization | `testCrossProposalAssessmentRejectsAtCanonicalization`, `testChangedAssessmentContentRejectsAtEvaluationHandoff`, `testAuthorizationRetainsPrivacySafeProposalAssessmentCorrelation` | Durable evidence and global completeness remain deferred | Resolved |
| — | — | C-02 | R2-05 | Same-domain role-specific issuers with one exact entitlement ceiling | `testSeparateAuthenticationAndIntentAuthoritiesCompose`, collector/cross-domain/duplicate/scope regressions | No signatures or process isolation | Resolved |
| — | — | C-06 | R2-06 | Complete non-consuming `AuthorizationConsumptionBinding` | `testDifferentAuthorizationsSharingCorrelationIDsRemainDistinct`, `testValidationRemainsRepeatableAndNonConsuming` | Atomic durable store remains deferred | Resolved |
| — | — | C-07 | R2-07 | Decision retains exact policy and snapshot content | `testSameIDPolicyWithUnmatchedRuleRejectsIssuance` | Structural in-memory equality is not cryptographic authenticity | Resolved |
| — | — | C-08 | R2-08 | Private strong boundary retention and `===` comparison | `testBoundaryIsStronglyRetainedAndReplacementRejects` | Genuine boundary possession remains privileged | Resolved |
| — | — | C-11 | R2-09 | Bounded `maximumEvaluationAgeSeconds` and explicit issuance time | freshness boundary/publication regressions | Time is explicit but untrusted | Resolved |
| — | — | C-12 | R2-10 | Overflow guard plus aggregate policy rule/node limits | maximum-generation and aggregate-limit regressions | Exact equality remains linear in bounded artifact size | Resolved |
| F-02 | — | C-13 | R2-11 | CI executes Phase 1–6 checkers plus build/test/strict lint | structural CI source checks | Scripts are guardrails, not proofs | Resolved |
| F-03 | FM-04 | C-09, C-15 | R2-12 | Normative docs, ADRs, examples, and migration reconciled | Phase 3–6 structural documentation checks | Historical prose remains historical only | Resolved |

## Architectural repairs

### Proposal and lineage continuity

`ProposalAssessmentClaim` contains only bounded privacy-safe identities. The
controlled reference binds an independent assessment ID, the raw proposal ID,
expected provenance IDs, expected influence collection IDs, and the private host
domain. `CanonicalRequest` retains it structurally outside v1 canonical bytes.
Phase 4 provenance and influence outputs retain the same reference, and
`EvaluationInput` requires equality. Complete decision and authorization
bindings carry it forward. Raw Phase 1 proposal declarations remain untrusted.

### Host authority topology and domain closure

The host owns one root `HostCapabilityBoundary` and may attenuate distinct
`HostAuthority` values by role. Authentication authority supplies the common
entitlement ceiling; every participating issuer must have that exact scope and
same private boundary. Duplicate role issuers and conflicting scopes reject.
Policy administration is an explicit role. Policy evaluation requires the
boundary independently and rejects before evaluation if either artifact belongs
to another domain.

### Exact resource-free semantics

Capabilities remain nonempty where required. Resource arrays may be exactly
empty when the canonical request derives no resources. Empty is no authority,
never wildcard. The standard intersection equations continue to apply.

### Authorization identity, policy, and consumption

The validation context independently states the expected authorization ID.
Policy decisions retain exact full snapshot and selected-policy values, and
issuance/validation compare them before re-evaluation. Validation returns a
complete future consumption binding but performs no mutation or I/O. The partial
replay scope is correlation-only.

### Time, limits, and boundary lifetime

Boundary-bearing controlled values privately retain the actual object and use
reference identity. Explicit issuance time is separate from evaluation time;
freshness is a bounded policy obligation. Policy successors guard overflow.
Snapshots reject more than 512 aggregate rules or 8,192 aggregate condition
nodes without truncation.

## Focused internal security review

| Question | RC0.2 answer |
|---|---|
| Can proposal A arguments receive proposal B lineage? | No; proposal assessment identity and expected lineage IDs must match at Phase 3/4 handoffs. |
| Can one role authority attest another role? | No; exact issuer and configured role are checked. |
| Can a mixed-boundary `PolicyDecision` exist? | Not through `PolicyEvaluator`; it rejects before rules. |
| Can resource-free requests complete the protocol? | Yes, with exact empty resource sets through validation. |
| Can another authorization ID satisfy expectations? | No; independent expected ID is compared first. |
| Can reused replay IDs collapse different authorizations? | No structurally; complete bindings differ. A future store must use them correctly. |
| Can same-ID policy content change invisibly? | No; exact snapshot and policy content are retained and compared. |
| Can a replacement boundary satisfy stale values? | No; controlled values strongly retain and compare the original object. |
| Can freshness be claimed without a measurable bound? | No; the old obligation was removed. |
| Can a version increment trap? | Policy and registry successor checks reject before overflow. |
| Can canonical bytes be mistaken for full equality? | The API and normative docs explicitly deny that implication. |
| Did a repair broaden authority? | No. Empty resources represent no authority; all other composition is equality or intersection. |
| Did Phase 7 behavior enter? | No. |

## Deployment blockers explicitly deferred

RC0.2 must not be deployed as a complete production authorization system until
later approved work supplies, integrates, and validates all of the following:

- cryptographic artifact authenticity and key/trust management;
- trusted time with rollback protection;
- durable replay storage and atomic consumption;
- revocation and current-snapshot enforcement;
- privacy-safe tamper-evident audit persistence;
- deployed executor implementation binding;
- distributed failure recovery and tool-level idempotency.

Absence of any required facility must fail closed under INV-017. RC0.2 makes no
claim that these facilities exist.

## Validation evidence

On 2026-07-16, the official Swift 6.0.3 Ubuntu container completed package
description, build, 397 normal and verbose XCTest methods with zero failures,
strict formatter lint, Phase 1–6 structural checks, and `git diff --check` for
the RC0.2 implementation baseline. Current-baseline macOS validation remains
pending and must not be inferred from the Linux result.
