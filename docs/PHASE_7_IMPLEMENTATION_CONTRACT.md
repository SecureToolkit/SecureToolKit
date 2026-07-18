# Phase 7 Implementation Contract — Human Confirmation

- Status: Implementation contract
- Accepted architecture: `PHASE_7_ARCHITECTURE_FINAL`
- Frozen predecessor protocol: `PROTOCOL_PHASE_1_6_FINAL`
- Frozen implementation baseline: `RC0_FINAL_1`
- Scope: deterministic human-confirmation semantics only

## 1. Authority and normative language

This document completes every implementation decision deferred by the accepted
Phase 7 architecture. It extends, but does not modify, the frozen Phase 1–6
protocol. If this document appears to conflict with the accepted architecture or
the frozen protocol, the earlier accepted artifact controls and Phase 7
processing MUST fail closed.

The words **MUST**, **MUST NOT**, **SHOULD**, **SHOULD NOT**, and **MAY** are
normative only when capitalized. Record and field names in this document are
language-neutral protocol labels. They do not prescribe Swift, Rust, memory
layout, serialization, or public API names.

Phase 7 introduces no wire format. “Record,” “field,” and “tuple” describe typed
structural values. Declaration order is used for specification and test-vector
identity only; it is not a byte encoding.

## 2. Frozen rules

Every implementation MUST preserve all of these rules:

- Model output cannot create Host evidence or authority.
- `deny` is terminal.
- `requireConfirmation` remains distinct from `allow`.
- An `allow` outcome is insufficient for Authorization.
- Confirmation is evidence, not Authorization.
- Authorization is evidence, not Execution.
- Validation is pure, repeatable, and non-consuming.
- Complete typed structural equality outranks identifier equality,
  canonicalization-v1 bytes, display equality, and semantic equivalence.
- Capabilities and Resources are intersection-only.
- Replay and Consumption identities are correlation only.
- Host-owned atomic Consumption of the complete binding remains mandatory
  before Execution.
- Phase 7 provides no Consumption, Execution, persistence, networking,
  cryptography, trusted clock, revocation, audit, or presentation UI.

## 3. Closed versions and compatibility profile

Every version below is a distinct typed version family. Each family admits
exactly the token `v1`, generation `1`.

| Version family | Exact accepted value |
|---|---|
| Phase 7 semantic version | `v1` |
| Confirmation Requirement representation | `v1` |
| Prospective Authorization Binding representation | `v1` |
| Confirmation Presentation Facts representation | `v1` |
| Confirmation Challenge Binding representation | `v1` |
| Confirmation Challenge representation | `v1` |
| Confirmation Presentation Evidence representation | `v1` |
| Confirmation Authority Evidence representation | `v1` |
| Confirmation Artifact Binding representation | `v1` |
| Confirmation Artifact representation | `v1` |
| Confirmation Validation Context representation | `v1` |
| Confirmed Issuance Eligibility representation | `v1` |
| Phase 7 Authorization Extension representation | `v1` |
| Phase 7 Authorization representation | `v1` |
| Phase 7 Authorization Consumption Binding representation | `v1` |
| Phase 7 Issuance Output representation | `v1` |
| Phase 7 Authorization Validation Context representation | `v1` |
| Phase 7 Authorization Reference representation | `v1` |
| Phase 7 Authorization Validation Result representation | `v1` |

There is no version negotiation. A producer MUST emit `v1`. A consumer MUST
accept only `v1` for the exact typed family being checked. Zero, an absent
version, a version from another family, and every unknown value MUST reject.
Implementations MUST NOT select “latest,” downgrade, upgrade, alias, translate,
or retry using another version.

Phase 7 `v1` requires the frozen Phase 1–6 `v1` values transitively bound by the
operation, including Schema v1, canonicalization v1, Evaluation Input v1,
Policy Decision v1, and the complete frozen Authorization Binding field model.
Canonicalization v1 is unchanged and does not encode any Phase 7 record.

## 4. Closed vocabularies

### 4.1 Confirmation requirement and response

| Vocabulary | Exact tokens and order |
|---|---|
| Confirmation Requirement kind | `humanConfirmationRequired` |
| Confirmation Response | `affirmative`, `nonAffirmative` |
| Presentation completeness | `allRequiredFieldsPresented` |
| Presentation interaction | `explicitBinaryChoice` |
| Confirmation Authority role | `confirmationAuthority` |
| Consumption contract | `atomicSingleUseRequired` |

The permitted-response tuple is exactly
`[affirmative, nonAffirmative]` in that order. It is not a set. Omission,
duplication, reordering, or addition rejects.

`confirmationAuthority` is a Phase 7 Role Authority token. It is appended after
the six frozen Phase 4 role tokens for Phase 7 deterministic role ordering. It
does not enter or alter the frozen Phase 1–6 role vocabulary. Authentication
Authority never implies Confirmation Authority.

### 4.2 Stable failure reasons

One failed Phase 7 transition returns exactly one primary reason selected using
the validation precedence in Section 13. The closed reasons, in precedence
order, are:

```text
limitExceeded
unknownField
duplicateField
missingField
unsupportedSemanticVersion
unsupportedRepresentationVersion
invalidIdentifier
invalidRequirement
decisionIneligible
obligationUnsatisfied
hostAuthorityMismatch
confirmationAuthorityMissing
confirmationAuthorityMismatch
subjectMismatch
tenantMismatch
sessionMismatch
delegationMismatch
challengeMismatch
artifactMismatch
invalidResponse
confirmationDeclined
presentationMismatch
invalidTimeOrder
challengeExpired
confirmationExpired
freshnessInvalid
policyMismatch
scopeMismatch
prospectiveAuthorizationMismatch
consumptionBindingMismatch
independentExpectationMismatch
requiredFacilityUnavailable
```

No implementation-specific exception name, debug description, or rejected
value is a protocol reason.

### 4.3 Safe field categories

A failure MAY contain exactly one of these field categories and MAY contain one
public unsigned limit value when the reason is `limitExceeded`:

```text
structure, semanticVersion, representationVersion, identifier, requirement,
policy, hostAuthority, confirmationAuthority, subject, tenant, session,
delegation, challenge, artifact, response, presentation, challengeLifetime,
confirmationLifetime, authorizationLifetime, freshness, capabilities,
resources, prospectiveAuthorization, replayIdentity, consumptionIdentity,
consumptionBinding, validationContext
```

The failure MUST NOT contain raw prompts, documents, tool output, credentials,
secrets, raw argument values, rejected identifier text, evidence payloads,
display strings, or free-form explanations. The tuple `(reason, field, limit?)`
is the complete portable semantic failure description; language-specific error
types are non-normative.

The Phase 7 Failure record contains exactly `reason`, `field`, and `limit`.
`reason` is required. `field` is either absent or one safe field category.
`limit` is present only when `reason` is `limitExceeded`; it is otherwise absent.
This closed variant rule admits no additional diagnostic payload.

## 5. Identifier grammars

The following Phase 7 identifiers use the frozen `lower-token(64)` grammar:

- Challenge Identity;
- Confirmation Identity;
- Confirmation Presentation Evidence Identity;
- Confirmation Authority Evidence Identity;
- Phase 7 Authorization Identity;
- Phase 7 replay identity; and
- Phase 7 Consumption identity.

Each is 1–64 ASCII octets. The first and last octets are `a`–`z` or `0`–`9`.
Interior octets are `a`–`z`, `0`–`9`, or `-`. Case folding, trimming, Unicode,
normalization, repair, aliases, empty values, and values over 64 octets reject.

Identifiers are exact correlation values. They prove no authenticity,
randomness, uniqueness, reservation, freshness, or single use. Equal identifiers
do not make records equal. A retry MUST use a different Challenge Identity, but
the core does not claim or implement global uniqueness.

Every inherited identifier retains its frozen grammar. Phase 7 makes the
64-octet bound a Protocol requirement for its Authorization, replay, and
Consumption identities; it does not reclassify the Phase 6 Reference limit.

## 6. Deterministic limits

All bounds are inclusive. Exceeding a bound rejects before truncation, partial
construction, or authoritative arithmetic.

| Item | Exact Phase 7 bound |
|---|---:|
| Challenge validity, `challengeExpiresAt - challengeIssuedAt` | 1–300 seconds |
| Confirmation validity, `confirmationExpiresAt - confirmedAt` | 1–3,600 seconds |
| Phase 7 identifier length | 1–64 ASCII octets |
| Permitted responses | Exactly 2 |
| Presentation Capabilities | 1–8 unique values |
| Presentation Resources | 0–16 unique values |
| Presentation reasons | 1–128 unique values |
| Presentation obligations | 0–128 unique values |
| Aggregate Phase 7-owned collection members in one valid Challenge Binding | 4–282 |
| Phase 7-owned record nesting | At most 8 records, root inclusive |
| Phase 7-owned structural nodes in any complete Phase 7 root artifact | At most 3,024 |
| Failure reasons returned by one failed transition | Exactly 1 |
| Safe field categories returned by one failed transition | 0 or 1 |

The aggregate-member count is the sum of the two response tokens and the
Capability, Resource, reason, and obligation members in Presentation Facts.
Inherited Phase 1–6 records retain all frozen collection, depth, node, byte, and
time bounds and are not counted again as Phase 7-owned members.

A Phase 7-owned structural node is one occurrence of a Phase 7 record, tuple,
set, list, scalar, enum, identifier, time, or collection member. Deliberately
repeated complete Phase 7 values are counted again at each occurrence. A
complete imported frozen Phase 1–6 value counts as one opaque Phase 7 node while
remaining independently subject to all of its internal frozen limits. An absent
variant payload counts as zero. Nesting counts only Phase 7 records along the
longest root-inclusive path; an imported frozen value terminates that path.
The 3,024-node maximum is reached by a maximum-sized Phase 7 Issuance Output;
other valid v1 roots are no larger.

All time values use the frozen explicit epoch-second domain
`0...4,102,444,800`. Arithmetic MUST first validate operand order, then use an
unsigned representation capable of every value in that domain. Overflow,
underflow, or unrepresentable arithmetic rejects with `invalidTimeOrder`.

## 7. Equality, duplicates, and ordering

Complete equality is recursive typed field equality. Every required field
occurs exactly once. An unknown field, duplicate occurrence, missing field,
wrong type, unknown closed value, or excessive value rejects the whole
transition.

Controlled records have no optional extension map. Only fields explicitly
marked as closed variant payloads may be absent; present payloads occur exactly
once. Phase 7 defines no independently optional field. Inherited optional
delegation state remains one exact frozen optional value.

Record declaration order has no semantic effect because no wire format exists.
An implementation accepting an occurrence-preserving draft MUST reject duplicate
or unknown names before constructing a controlled record. A fixed-arity typed
constructor satisfies this requirement by making those states unrepresentable;
its negative conformance harness MUST still demonstrate fail-closed behavior for
malformed internal fixtures.

Ordering is exact:

- the permitted-response tuple uses the Section 4 order;
- Capability and Resource sets are unique and ASCII-byte sorted;
- reasons use the frozen reason order and are unique;
- obligations use the frozen obligation-key order and are unique;
- inherited arrays and transformation lists retain their frozen significant
  order and duplicate behavior; and
- repeated comparison fields MUST equal their controlling complete value.

Set input order is non-semantic and MUST normalize to the required order before
controlled construction. Tuple and inherited ordered-list order is semantic.

## 8. Controlled artifacts and exact fields

Every field below is required and occurs exactly once unless its table defines
a closed variant-presence rule. “Exact” means complete typed structural
equality, including all transitive content.

### 8.1 Confirmation Requirement

| Field | Type and owner |
|---|---|
| `representationVersion` | Confirmation Requirement version `v1`; core-owned |
| `semanticVersion` | Phase 7 semantic version `v1`; core-owned |
| `kind` | `humanConfirmationRequired`; core-derived |
| `policyDecision` | Exact unchanged controlled Policy Decision; evaluator-owned input |

The core derives this record only when the Decision is either
`requireConfirmation`, or `allow` with an exact retained
`requireConfirmation` obligation. Both paths produce the same `kind` and later
semantics. The different unchanged Decisions remain structurally different.
`deny`, indeterminate, ordinary `allow`, and structurally invalid Decisions are
ineligible.

### 8.2 Prospective Authorization Binding

| Field | Type and owner |
|---|---|
| `representationVersion` | Prospective Binding version `v1`; core-owned |
| `semanticVersion` | Phase 7 semantic version `v1`; core-owned |
| `authorizationID` | Phase 7 Authorization Identity; Host-supplied |
| `authorizationVersion` | Phase 7 Authorization version `v1`; core-owned |
| `authorizationGeneration` | Exact positive renewal-bound UInt64 generation; Host-supplied and checked |
| `frozenAuthorizationBinding` | Exact frozen `AuthorizationBinding` field set; core-derived |
| `effectiveScope` | Exact intersection-only frozen Authorization scope; core-recomputed |
| `lifetime` | Exact prospective inclusive `issuedAt`, exclusive `expiresAt`, and maximum lifetime; Host-supplied and checked |
| `freshness` | Exact evaluation time and Intent renewal generation; core-derived |
| `replayID` | Phase 7 replay identity; Host-supplied |
| `consumptionID` | Phase 7 Consumption identity; Host-supplied |
| `consumptionContract` | `atomicSingleUseRequired`; core-owned |

`frozenAuthorizationBinding` contains exactly the frozen fields
`policyDecision`, `evaluationInput`, `canonicalRequest`, `toolDefinition`,
`hostAuthority`, `registrySnapshot`, `policySnapshot`, `subjectID`, `tenantID`,
`sessionBinding`, and `delegationID`. Deliberately repeated fields MUST equal the
controlling values in the complete Evaluation Input and Policy Decision.

This is a prospective structural binding, not a Phase 6 Authorization. It may
bind a confirmation-requiring Decision that the frozen Phase 6 issuer correctly
rejects. It MUST NOT be passed off as, converted to, or validated as a Phase 6
Authorization.

### 8.3 Confirmation Presentation Facts

| Field | Exact source |
|---|---|
| `representationVersion` | Presentation Facts version `v1` |
| `toolID` | Tool Definition in the prospective binding |
| `toolVersion` | Tool Definition in the prospective binding |
| `toolDefinitionID` | Tool Definition in the prospective binding |
| `toolTitle` | Exact reviewed Tool display title |
| `toolSafeSummary` | Exact reviewed Tool safe summary |
| `risk` | Exact reviewed Tool risk token |
| `sideEffect` | Exact reviewed Tool side-effect token |
| `reversibility` | Exact reviewed Tool reversibility token |
| `subjectID` | Exact prospective subject |
| `tenantID` | Exact prospective tenant |
| `decisionOutcome` | Exact unchanged Policy Decision outcome |
| `decisionReasons` | Exact unique frozen-ordered Decision reasons |
| `obligations` | Exact unique frozen-ordered retained obligations |
| `effectiveCapabilities` | Exact unique ASCII-ordered prospective Capabilities |
| `effectiveResources` | Exact unique ASCII-ordered prospective Resources |
| `evaluationTime` | Exact bound evaluation time |
| `challengeExpiresAt` | Exact exclusive Challenge expiry |
| `authorizationIssuedAt` | Exact prospective inclusive issuance time |
| `authorizationExpiresAt` | Exact prospective exclusive Authorization expiry |

Every field is core-derived. No Model label, free text, raw prompt, document,
tool output, raw argument value, credential, secret, or unreviewed summary may
enter Presentation Facts. Resource identifiers are eligible only because the
frozen protocol requires controlled lower-token identifiers and prohibits raw
or sensitive content in correlation identifiers; a Host that violates that
obligation is not conforming.

### 8.4 Confirmation Challenge Binding and Challenge

Confirmation Challenge Binding fields:

| Field | Type and owner |
|---|---|
| `representationVersion` | Challenge Binding version `v1`; core-owned |
| `semanticVersion` | Phase 7 semantic version `v1`; core-owned |
| `challengeID` | Challenge Identity; Host-supplied |
| `requirement` | Exact Confirmation Requirement; core-derived |
| `prospectiveAuthorization` | Exact Prospective Authorization Binding; core-derived from explicit inputs |
| `challengeIssuedAt` | Inclusive explicit time; Host-supplied |
| `challengeExpiresAt` | Exclusive explicit time; Host-supplied |
| `permittedResponses` | Exact tuple `[affirmative, nonAffirmative]`; core-owned |
| `presentationFacts` | Exact Confirmation Presentation Facts; core-derived |

The prospective binding transitively owns the exact Host domain, identity,
context, Intent, request, Registry, Schema, typed arguments, Resources,
Proposal Assessment, lineage, policy, scope, Authorization, freshness, replay,
and Consumption values required by the accepted architecture. Presentation
Facts deliberately repeat safe values and MUST equal those controlling values.

The Challenge contains exactly:

| Field | Type and owner |
|---|---|
| `representationVersion` | Challenge version `v1`; core-owned |
| `binding` | Exact complete Challenge Binding; core-owned |

Neither record contains Confirmation Identity, response, response-produced
authority evidence, `confirmedAt`, Confirmation expiry, Artifact, Eligibility,
issued Authorization, or final Consumption Binding.

### 8.5 Confirmation Presentation Evidence

| Field | Type and owner |
|---|---|
| `representationVersion` | Presentation Evidence version `v1`; core-owned |
| `evidenceID` | Presentation Evidence Identity; Host-supplied |
| `challengeID` | Exact presented Challenge Identity; Host-supplied and checked |
| `presentationFacts` | Exact facts presented; Host-supplied from the Challenge and checked |
| `subjectID` | Exact subject to whom presentation occurred; Host-supplied and checked |
| `hostAuthorityDomain` | Exact opaque Host authority domain; retained Host input |
| `presentedAt` | Explicit presentation time; Host-supplied |
| `completeness` | `allRequiredFieldsPresented`; Host-asserted and checked |
| `interaction` | `explicitBinaryChoice`; Host-asserted and checked |

This controlled evidence is a minimum integration claim, not proof of honest
pixels, accessibility, localization, or human comprehension. It can be created
only by a restricted Host presentation path after presenting every Presentation
Facts field from the exact Challenge without substitution, omission, or
truncation. No UI is specified.

### 8.6 Confirmation Authority Evidence

| Field | Type and owner |
|---|---|
| `representationVersion` | Authority Evidence version `v1`; core-owned |
| `evidenceID` | Confirmation Authority Evidence Identity; Host-supplied |
| `role` | `confirmationAuthority`; core-owned |
| `roleAuthority` | Exact attenuated Role Authority; independently retained Host input |
| `hostAuthorityDomain` | Exact opaque Host domain; independently retained Host input |
| `subjectID` | Exact authenticated confirmer; Host-supplied through the restricted path |
| `tenantID` | Exact tenant; Host-supplied through the restricted path |
| `sessionBinding` | Exact session state; Host-supplied through the restricted path |
| `delegationID` | Exact inherited optional delegation state |
| `challengeID` | Exact Challenge Identity to which the act responded |
| `presentationEvidenceID` | Exact Presentation Evidence Identity |
| `response` | Exact `affirmative` response |
| `confirmedAt` | Exact explicit response time |
| `authorityIssuedAt` | Inclusive authority-evidence issue time |
| `authorityExpiresAt` | Exclusive authority-evidence expiry |

The Role Authority MUST belong to the same exact Host Capability Boundary and
the same exact entitlement ceiling as the Host Authority in the prospective
binding, and it MUST authorize only the confirmation fact class. Authentication
Authority, descriptive domain equality, artifact content, or a parallel
boundary cannot substitute.

### 8.7 Confirmation Artifact Binding and Artifact

Confirmation Artifact Binding fields:

| Field | Type and owner |
|---|---|
| `representationVersion` | Artifact Binding version `v1`; core-owned |
| `challengeBinding` | Exact complete Challenge Binding; core-owned from the Challenge |
| `confirmationID` | Confirmation Identity; Host-supplied |
| `confirmationAuthorityEvidence` | Exact Authority Evidence; restricted Host path |
| `presentationEvidence` | Exact Presentation Evidence; restricted Host path |
| `response` | Exact `affirmative`; restricted Host path and checked |
| `confirmedAt` | Inclusive explicit response time; Host-supplied and checked |
| `confirmationExpiresAt` | Exclusive explicit Confirmation expiry; Host-supplied and checked |

Repeated response, time, identity, presentation, domain, and subject fields MUST
equal their controlling records. The Artifact contains exactly:

| Field | Type and owner |
|---|---|
| `representationVersion` | Artifact version `v1`; core-owned |
| `binding` | Exact complete Artifact Binding; core-owned |

Only an explicit authenticated `affirmative` response can produce an Artifact.
`nonAffirmative` rejects Artifact construction with `confirmationDeclined` and
no partial Artifact. Silence, timeout, dismissal, display, generic interaction,
previous activity, authentication, session continuation, Model output, defaults,
and unknown or indeterminate state produce no Artifact.

### 8.8 Confirmation Validation Context

Every expectation is independently retained by the Host and MUST NOT be copied
from the Artifact under validation.

| Field | Exact expectation |
|---|---|
| `representationVersion` | Confirmation Validation Context version `v1` |
| `semanticVersion` | Phase 7 semantic version `v1` |
| `expectedRequirement` | Exact Confirmation Requirement |
| `expectedProspectiveAuthorization` | Exact Prospective Authorization Binding |
| `expectedChallengeID` | Exact Challenge Identity |
| `expectedConfirmationID` | Exact Confirmation Identity |
| `expectedChallengeBinding` | Exact complete Challenge Binding |
| `expectedArtifactBinding` | Exact complete Artifact Binding independently retained after construction |
| `expectedPresentationEvidence` | Exact complete Presentation Evidence |
| `expectedConfirmationAuthorityEvidence` | Exact complete Authority Evidence |
| `expectedHostAuthorityDomain` | Exact opaque Host domain expectation |
| `validationTime` | Exact explicit time, equal to prospective `issuedAt` for issuance eligibility |

The independently retained Host Capability Boundary is supplied separately to
the validation transition and is not a field recoverable from an Artifact.

### 8.9 Confirmed Issuance Eligibility

| Field | Type and owner |
|---|---|
| `representationVersion` | Eligibility version `v1`; validator-owned |
| `semanticVersion` | Phase 7 semantic version `v1`; validator-owned |
| `requirement` | Exact validated Requirement |
| `prospectiveAuthorization` | Exact validated Prospective Binding |
| `challengeBinding` | Exact validated Challenge Binding |
| `artifactBinding` | Exact validated affirmative Artifact Binding |
| `validationTime` | Exact Context validation time |

Only the pure confirmation validator constructs Eligibility. It is transient,
immutable, non-consuming, and non-authoritative. It contains no final
Consumption Binding and cannot be used for another prospective Authorization.

### 8.10 Phase 7 Authorization Extension and Authorization

The Extension contains exactly:

| Field | Type |
|---|---|
| `representationVersion` | Phase 7 Authorization Extension version `v1` |
| `requirement` | Exact Confirmation Requirement |
| `challengeBinding` | Exact complete Challenge Binding |
| `artifactBinding` | Exact complete affirmative Artifact Binding |

The Phase 7 Authorization contains exactly:

| Field | Type and source |
|---|---|
| `representationVersion` | Phase 7 Authorization version `v1`; issuer-owned |
| `semanticVersion` | Phase 7 semantic version `v1`; issuer-owned |
| `id` | Exact prospective Authorization Identity |
| `generation` | Exact prospective renewal-bound generation |
| `binding` | Exact prospective frozen Authorization Binding |
| `scope` | Exact prospective effective scope |
| `lifetime` | Exact prospective lifetime |
| `freshness` | Exact prospective freshness |
| `replay` | Exact replay identity, Consumption identity, replay scope, and `atomicSingleUseRequired` reconstructed from prospective values |
| `confirmation` | Exact Phase 7 Authorization Extension |

This is not a Phase 6 Authorization and MUST NOT be accepted by the Phase 6
validator. The frozen Phase 6 Authorization representation and issuer remain
unchanged. The Phase 7 Authorization contains no final Phase 7 Consumption
Binding, making subsequent binding construction non-circular.

### 8.11 Final Phase 7 Authorization Consumption Binding

| Field | Type and source |
|---|---|
| `representationVersion` | Phase 7 Consumption Binding version `v1` |
| `authorization` | Exact complete Phase 7 Authorization |
| `prospectiveAuthorization` | Exact complete Prospective Authorization Binding |
| `frozenAuthorizationBinding` | Exact repeated frozen Authorization Binding |
| `requirement` | Exact repeated Confirmation Requirement |
| `challengeBinding` | Exact repeated Challenge Binding |
| `artifactBinding` | Exact repeated affirmative Artifact Binding |
| `replayID` | Exact repeated replay identity |
| `consumptionID` | Exact repeated Consumption identity |
| `consumptionContract` | `atomicSingleUseRequired` |

Every repeated field MUST equal its controlling value in `authorization` and
`prospectiveAuthorization`. This record is constructed only after the Phase 7
Authorization exists. The Authorization does not contain this record, so no
direct or transitive recursion exists.

The Phase 7 Issuance Output contains exactly:

| Field | Type |
|---|---|
| `representationVersion` | Phase 7 Issuance Output version `v1` |
| `authorization` | Exact Phase 7 Authorization |
| `consumptionBinding` | Exact final Phase 7 Consumption Binding |

The output is controlled evidence, not Consumption or Execution.

### 8.12 Phase 7 Authorization Validation Context and result

The Context contains exactly:

| Field | Exact independent expectation |
|---|---|
| `representationVersion` | Phase 7 Authorization Validation Context version `v1` |
| `semanticVersion` | Phase 7 semantic version `v1` |
| `frozenContext` | Complete frozen Authorization Validation Context fields |
| `expectedAuthorizationVersion` | Phase 7 Authorization version `v1` |
| `expectedRequirement` | Exact Confirmation Requirement |
| `expectedChallengeID` | Exact Challenge Identity |
| `expectedConfirmationID` | Exact Confirmation Identity |
| `expectedChallengeBinding` | Exact complete Challenge Binding |
| `expectedArtifactBinding` | Exact complete Artifact Binding |
| `expectedPresentationEvidence` | Exact complete Presentation Evidence |
| `expectedConfirmationAuthorityEvidence` | Exact complete Authority Evidence |
| `expectedHostAuthorityDomain` | Exact opaque Host domain |

The explicit Validation time and genuine retained Host Capability Boundary are
separate transition inputs. The Context MUST NOT contain a caller-supplied
expected final Phase 7 Consumption Binding. Validation reconstructs that value
from independent expectations and compares it with the submitted binding.

`frozenContext` contains exactly the frozen fields `authorizationID`, `version`,
`generation`, `policyDecision`, `evaluationInput`, `canonicalRequest`,
`toolDefinition`, `registrySnapshot`, `policySnapshot`, `subjectID`, `tenantID`,
`sessionBinding`, `delegationID`, `scope`, `lifetime`, `replayID`, and
`consumptionID`, with their frozen Phase 6 meanings and limits.

A successful Phase 7 Authorization Reference contains exactly:

| Field | Type |
|---|---|
| `representationVersion` | Phase 7 Authorization Reference version `v1` |
| `authorizationID` | Exact validated Authorization Identity |
| `authorizationVersion` | Phase 7 Authorization version `v1` |
| `authorizationGeneration` | Exact validated generation |
| `validatedAt` | Explicit Validation time |
| `consumptionBinding` | Exact reconstructed Phase 7 Consumption Binding |
| `consumptionContract` | `atomicSingleUseRequired` |

The Validation Result contains exactly:

| Field | Type |
|---|---|
| `representationVersion` | Phase 7 Validation Result version `v1` |
| `outcome` | Exact closed state `successful` or `failed` |
| `reference` | Present exactly for `successful`; absent for `failed` |
| `failure` | Present exactly for `failed`; absent for `successful` |

The success/failure alternatives are mutually exclusive. A successful Reference
is not Authorization, Consumption, replay prevention, or permission to execute.

## 9. Time and freshness rules

The exact ordering is:

```text
evaluationTime <= challengeIssuedAt <= presentedAt <= confirmedAt
confirmedAt <= authorizationIssuedAt
authorizationIssuedAt < authorizationExpiresAt
confirmedAt < confirmationExpiresAt
authorizationExpiresAt <= confirmationExpiresAt
challengeIssuedAt < challengeExpiresAt
authorityIssuedAt <= confirmedAt < authorityExpiresAt
confirmationExpiresAt <= authorityExpiresAt
```

Additional requirements:

1. Challenge duration is at most 300 seconds.
2. Confirmation duration is at most 3,600 seconds.
3. `confirmedAt` MUST be at or after Challenge issuance and strictly before
   Challenge expiry.
4. `presentedAt` MUST be at or after Challenge issuance and no later than
   `confirmedAt`.
5. Confirmation validation for issuance MUST use `validationTime` exactly equal
   to the prospective Authorization `issuedAt`.
6. At that validation time, the Artifact MUST be live:
   `confirmedAt <= validationTime < confirmationExpiresAt`.
7. Later Authorization Validation MUST use its separately supplied explicit
   Validation time and require both Authorization and Confirmation to be live.
8. Later Challenge expiry alone MUST NOT invalidate a timely Artifact.
9. Challenge, Confirmation, Authority Evidence, Authorization, Intent, Security
   Context, and applicable Host-attestation intervals MUST intersect at every
   transition where they are required.
10. Authorization expiry MUST NOT exceed Confirmation expiry or any frozen
    bound-input expiry.
11. Every frozen maximum-evaluation-age and Authorization-lifetime rule remains
    active. Exact maximum-age equality remains valid.

Challenge expiry MAY be later than the prospective Authorization issuance time.
In that case the Challenge remains response-capable only for a different future
prospective Authorization; an Artifact for the bound prospective Authorization
still requires `confirmedAt <= authorizationIssuedAt`. Reusing the Challenge or
Artifact with changed prospective values is prohibited, so a later response
requires a new Challenge.

## 10. Presentation contract

The Challenge Binding is the sole controlled presentation source. A conforming
Host presentation integration MUST:

1. derive every displayed security fact only from `presentationFacts` in the
   exact Challenge Binding;
2. present all fields in Section 8.3 without omission, substitution, semantic
   rewriting, or truncation;
3. distinguish the exact `affirmative` and `nonAffirmative` choices;
4. bind the collected choice to the exact Challenge Identity and complete
   Challenge Binding;
5. produce exact Presentation Evidence through a restricted Host path; and
6. treat formatting, layout, localization, accessibility, and display order as
   non-authoritative.

Localization MAY add non-authoritative display text, but the controlled facts
and collected response token remain exact. Model-generated text MUST NOT replace
or modify a controlled fact. No conformance claim can be made if any required
fact was hidden, omitted, summarized in place of the controlled value, or
truncated.

This section defines field completeness and evidence only. It defines no UI,
dialog, button, screen, transport, or human-factors design.

## 11. Construction and transition rules

### 11.1 Requirement derivation

The core MUST validate the complete Decision and derive one Requirement only
for the two accepted trigger paths. It MUST preserve the original Decision
unchanged and MUST NOT synthesize an `allow` outcome.

### 11.2 Challenge construction

The core MUST independently recheck the retained Host boundary, complete
Decision and Evaluation Input continuity, exact policy selection, prospective
scope, identity, lifetime, freshness, replay, and Consumption parameters before
constructing the Challenge Binding. It then derives Presentation Facts and
constructs the Challenge. Failure produces no partial Challenge.

### 11.3 Response and Artifact construction

Only the restricted Confirmation Authority path may supply Authority Evidence.
It MUST receive the exact controlled Challenge and exact Presentation Evidence,
an explicit response, Confirmation Identity, explicit times, and the retained
Host boundary. Only `affirmative` advances. The constructor validates all
bindings and time rules before producing the Artifact atomically.

`nonAffirmative` is terminal for that Challenge. Retry requires a new Challenge
Identity, new Challenge Binding, new Presentation Evidence, and new response.
Unchanged prospective operation content MAY be reused; changed content MUST NOT.
Because Phase 7 has no persistence or used-state transition, retaining the
decline and preventing later resubmission of the same Challenge is a mandatory
Host workflow obligation. The core deterministically returns
`confirmationDeclined`; it does not claim durable terminal-state enforcement.

### 11.4 Pure confirmation validation

The validator receives the exact Challenge, Artifact, independent Confirmation
Validation Context, and retained Host boundary. It performs no mutation, I/O,
reservation, replay check, Consumption, or Execution. Success produces only
Eligibility. Repeated identical inputs MUST return exactly equal results.

### 11.5 Confirmed issuance

The Phase 7 issuer receives Eligibility, the exact original issuance inputs,
the exact Registry and Policy Snapshots, and the retained Host boundary. It
MUST:

1. revalidate Eligibility against every exact input;
2. repeat all frozen Host-domain, request, identity, Registry, Tool Definition,
   Schema, Proposal Assessment, Intent, Security Context, lineage, policy,
   obligation, freshness, lifetime, and scope checks;
3. re-evaluate policy and reproduce the exact unchanged confirmation-requiring
   Decision;
4. treat only the exact Confirmation Requirement as satisfied;
5. independently enforce every other obligation;
6. recompute exact scope and prospective continuity;
7. construct the Phase 7 Authorization;
8. then construct the final non-circular Consumption Binding; and
9. return one complete Issuance Output or no output.

The frozen Phase 6 issuer is unchanged and remains unable to issue for either
confirmation path.

### 11.6 Pure Phase 7 Authorization Validation

Validation receives the Phase 7 Authorization, submitted final Consumption
Binding, independent Phase 7 Validation Context, retained Host boundary, and
explicit Validation time. It repeats every frozen Validation check, checks all
confirmation records and time rules, re-evaluates policy, reconstructs the
Requirement, reconstructs the final binding from independent expectations, and
compares complete equality.

Success returns one Reference and the mandatory Consumption contract. Validation
does not consume either confirmation or Authorization. Missing or failed future
atomic Consumption continues to block Execution.

## 12. Authority and access-control realization

The following semantic construction boundaries are mandatory:

| Value | Sole permitted constructor class |
|---|---|
| Requirement | Core Requirement derivation transition |
| Prospective Authorization Binding | Core Challenge preparation transition |
| Presentation Facts | Core deterministic derivation |
| Challenge Binding and Challenge | Core Challenge constructor |
| Presentation Evidence | Restricted authenticated Host presentation path |
| Confirmation Authority Evidence | Restricted Confirmation Authority path |
| Artifact Binding and Artifact | Core affirmative Artifact constructor using genuine authority inputs |
| Eligibility | Pure confirmation validator |
| Phase 7 Authorization and Issuance Output | Controlled Phase 7 issuer |
| Final Consumption Binding | Final binding constructor after Authorization |
| Authorization Reference and Validation Result | Pure Phase 7 Authorization validator |

Production code MUST NOT expose arbitrary construction, memberwise
construction, generic decoding, mutation, subclassing, unchecked copying, or a
public “test” bypass for controlled artifacts. Language-specific visibility,
sealed types, modules, capabilities, or constructors are non-normative; the
observable construction authority above is normative. Test-only malformed
fixtures MUST be unavailable to production linkage.

Host code MUST independently retain the genuine Host Capability Boundary,
Confirmation Authority, expectations, and explicit times. Artifact-derived
reconstruction of any trust root is non-conforming.

## 13. Deterministic validation precedence

Every transition validates in this order and stops at the first failing class:

1. aggregate-limit, occurrence, unknown-field, duplicate-field, and
   missing-field checks;
2. semantic and representation versions;
3. identifier and closed-vocabulary validity;
4. controlled-construction and retained-boundary validity;
5. Requirement derivation and Decision eligibility;
6. complete independent expectation and binding equality;
7. subject, tenant, session, delegation, domain, and Role Authority continuity;
8. explicit response and Presentation Evidence;
9. time ordering, interval validity, duration limits, and arithmetic safety;
10. exact policy selection, re-evaluation, Decision continuity, and obligations;
11. exact Capability and Resource recomputation;
12. prospective-to-issued Authorization continuity; and
13. final Consumption Binding reconstruction and equality.

Within one class, fields are checked in the declaration order in Section 8.
The first failed check selects the stable reason and safe field. Implementations
MUST NOT expose a later failure when an earlier failure is present. This rule
ensures identical Swift and Rust failure behavior without defining exception
mechanics.

For structural drafts, hard count, depth, and node limits are checked before
examining field content. If within limits, unknown names are checked in ASCII
name order, duplicate known fields in Section 8 declaration order, and missing
fields in Section 8 declaration order. This bounded preflight prevents an
oversized input from forcing unbounded diagnostic work.

## 14. Migration and interoperability

- Existing Phase 1–6 artifacts remain governed by their frozen validators.
- A Phase 6 Authorization MUST NOT be upgraded, wrapped, or reinterpreted as a
  Phase 7 Authorization after issuance.
- A confirmation-requiring operation requires a newly constructed Phase 7
  Challenge and the complete Phase 7 lifecycle.
- A Phase 7 Authorization MUST NOT be downgraded to Phase 6 or accepted by a
  Phase 6-only validator.
- Changed request, Decision, policy, scope, time, identity, renewal, replay,
  Consumption, Challenge, presentation, or Artifact content requires a new
  Challenge and affirmative response.
- A renewal is a new logical operation and requires new confirmation.
- Unknown future versions fail closed. There is no compatibility range.
- No in-place migration or artifact rewriting is permitted.
- Cross-language conformance is structural: two implementations given equal
  typed inputs MUST produce equal controlled fields, ordering, outcomes, safe
  failures, and boundaries.
- Cross-process interchange is not claimed because no wire format,
  cryptographic authenticity, or portable artifact representation exists.

An implementation claiming Phase 7 v1 conformance MUST implement the complete
contract. Partial profiles, optional security fields, vendor extensions, and
permissive unknown-field handling are not conforming.

## 15. Security consequences and exclusions

This contract does not make explicit time trustworthy, identities unique,
artifacts portable or authentic, Validation consuming, or Execution safe. It
does not define withdrawal, revocation, storage, replay persistence, audit,
networking, cryptography, trusted time, a Consumption facility, an Executor, or
deployment behavior. Production remains NO-GO until every frozen production
prerequisite is supplied and separately approved.

The complete conformance requirements are in
[PHASE_7_CONFORMANCE_REQUIREMENTS.md](PHASE_7_CONFORMANCE_REQUIREMENTS.md). The
mandatory test inventory is in
[PHASE_7_TEST_MATRIX.md](PHASE_7_TEST_MATRIX.md).

## 16. Implementation readiness

READY FOR IMPLEMENTATION
