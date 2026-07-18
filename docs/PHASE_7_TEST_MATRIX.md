# Phase 7 Test Matrix

- Contract: [Phase 7 Implementation Contract](PHASE_7_IMPLEMENTATION_CONTRACT.md)
- Conformance: [Phase 7 Conformance Requirements](PHASE_7_CONFORMANCE_REQUIREMENTS.md)
- Status: Normative minimum conformance suite

## 1. Test-suite rules

Every test is deterministic, performs no I/O, reads no ambient clock, and uses
explicit immutable fixtures. A failed constructor or transition MUST return no
partial controlled artifact. A test MUST compare complete typed values, stable
failure reason, safe field, and optional public limit where applicable.

The suite MUST provide a privileged malformed-fixture harness that is linked
only into tests. Production code MUST NOT expose that harness or any equivalent
unchecked construction path.

All positive fixtures use exact valid frozen Phase 1–6 values. Unless a test
states otherwise, the canonical fixture uses:

- Phase 7 and every representation version `v1`;
- distinct valid lower-token identifiers;
- a genuine retained Host boundary and common entitlement ceiling;
- exact subject, tenant, session, and absent delegation;
- both confirmation triggers as parameterized variants;
- `evaluationTime = 1,000`;
- `challengeIssuedAt = 1,010`;
- `presentedAt = 1,020`;
- `confirmedAt = 1,030`;
- `challengeExpiresAt = 1,040`;
- `authorizationIssuedAt = 1,040`;
- `authorizationExpiresAt = 1,100`;
- `confirmationExpiresAt = 1,100`;
- `authorityIssuedAt = 1,000`;
- `authorityExpiresAt = 1,100`; and
- exact independently retained Validation Contexts.

## 2. Mandatory per-field expansion

For every field listed in Section 3, the suite MUST materialize all nine test
families below. A field is not covered merely because its containing record has
one aggregate equality test. Each generated test name MUST contain the artifact
code, field code, and family code.

| Family | Required test for every field |
|---|---|
| `EQ` — equality | Independently construct two records with equal complete field content and prove exact equality and equal transition result. |
| `SUB` — substitution | Replace only the field with another valid same-typed value from a distinct fixture; prove inequality and rejection at the first applicable transition. |
| `MUT` — mutation | Change the smallest security-relevant constituent transitively reachable through the field while retaining outer identifiers; prove rejection. |
| `OMIT` — omission | Omit the field in the malformed harness; prove `missingField`, no default, and no partial output. For a closed variant payload, prove both that omission rejects in the branch requiring it and that absence succeeds in the branch prohibiting it. |
| `DUP` — duplicate | Supply the field twice in an occurrence-preserving malformed draft; prove `duplicateField` before semantic evaluation. |
| `ORD` — ordering | For scalar/fixed record fields, vary construction argument or declaration order and prove equal named-field semantics; for tuples/ordered lists, reorder and prove rejection or inequality; for sets, permute input and prove normalization, then test duplicate rejection. |
| `BND` — boundary | Exercise every valid minimum/maximum and nearest invalid state for the field's type, collection, grammar, time, or transitive frozen bound. Fixed closed tokens test exact token and nearest unknown token. |
| `VER` — version | Exercise the field under its supported parent `v1`, then mutate the nearest owning or nested representation version and prove fail-closed rejection without fallback. Version fields additionally test absent, zero, cross-family `v1`, and unknown values. |
| `FC` — fail closed | Combine an invalid field with otherwise valid authority-bearing input; prove no controlled successor, no authority broadening, the required stable safe failure, and no prohibited data leakage. |

The canonical test identifier is:

```text
P7-FLD-<artifact>-<field>-<family>
```

For example, `P7-FLD-CB-challengeID-SUB` substitutes only the Challenge Identity
while retaining all other Challenge Binding content.

## 3. Complete field inventory

Every field below expands to the nine Section 2 tests.

| Artifact code | Artifact | Field codes |
|---|---|---|
| `REQ` | Confirmation Requirement | `representationVersion`, `semanticVersion`, `kind`, `policyDecision` |
| `PAB` | Prospective Authorization Binding | `representationVersion`, `semanticVersion`, `authorizationID`, `authorizationVersion`, `authorizationGeneration`, `frozenAuthorizationBinding`, `effectiveScope`, `lifetime`, `freshness`, `replayID`, `consumptionID`, `consumptionContract` |
| `PF` | Confirmation Presentation Facts | `representationVersion`, `toolID`, `toolVersion`, `toolDefinitionID`, `toolTitle`, `toolSafeSummary`, `risk`, `sideEffect`, `reversibility`, `subjectID`, `tenantID`, `decisionOutcome`, `decisionReasons`, `obligations`, `effectiveCapabilities`, `effectiveResources`, `evaluationTime`, `challengeExpiresAt`, `authorizationIssuedAt`, `authorizationExpiresAt` |
| `CB` | Confirmation Challenge Binding | `representationVersion`, `semanticVersion`, `challengeID`, `requirement`, `prospectiveAuthorization`, `challengeIssuedAt`, `challengeExpiresAt`, `permittedResponses`, `presentationFacts` |
| `CH` | Confirmation Challenge | `representationVersion`, `binding` |
| `PE` | Confirmation Presentation Evidence | `representationVersion`, `evidenceID`, `challengeID`, `presentationFacts`, `subjectID`, `hostAuthorityDomain`, `presentedAt`, `completeness`, `interaction` |
| `AE` | Confirmation Authority Evidence | `representationVersion`, `evidenceID`, `role`, `roleAuthority`, `hostAuthorityDomain`, `subjectID`, `tenantID`, `sessionBinding`, `delegationID`, `challengeID`, `presentationEvidenceID`, `response`, `confirmedAt`, `authorityIssuedAt`, `authorityExpiresAt` |
| `AB` | Confirmation Artifact Binding | `representationVersion`, `challengeBinding`, `confirmationID`, `confirmationAuthorityEvidence`, `presentationEvidence`, `response`, `confirmedAt`, `confirmationExpiresAt` |
| `AR` | Confirmation Artifact | `representationVersion`, `binding` |
| `CVC` | Confirmation Validation Context | `representationVersion`, `semanticVersion`, `expectedRequirement`, `expectedProspectiveAuthorization`, `expectedChallengeID`, `expectedConfirmationID`, `expectedChallengeBinding`, `expectedArtifactBinding`, `expectedPresentationEvidence`, `expectedConfirmationAuthorityEvidence`, `expectedHostAuthorityDomain`, `validationTime` |
| `EL` | Confirmed Issuance Eligibility | `representationVersion`, `semanticVersion`, `requirement`, `prospectiveAuthorization`, `challengeBinding`, `artifactBinding`, `validationTime` |
| `EXT` | Phase 7 Authorization Extension | `representationVersion`, `requirement`, `challengeBinding`, `artifactBinding` |
| `AUTH` | Phase 7 Authorization | `representationVersion`, `semanticVersion`, `id`, `generation`, `binding`, `scope`, `lifetime`, `freshness`, `replay`, `confirmation` |
| `FCB` | Final Phase 7 Authorization Consumption Binding | `representationVersion`, `authorization`, `prospectiveAuthorization`, `frozenAuthorizationBinding`, `requirement`, `challengeBinding`, `artifactBinding`, `replayID`, `consumptionID`, `consumptionContract` |
| `IO` | Phase 7 Issuance Output | `representationVersion`, `authorization`, `consumptionBinding` |
| `AVC` | Phase 7 Authorization Validation Context | `representationVersion`, `semanticVersion`, `frozenContext`, `expectedAuthorizationVersion`, `expectedRequirement`, `expectedChallengeID`, `expectedConfirmationID`, `expectedChallengeBinding`, `expectedArtifactBinding`, `expectedPresentationEvidence`, `expectedConfirmationAuthorityEvidence`, `expectedHostAuthorityDomain` |
| `REF` | Phase 7 Authorization Reference | `representationVersion`, `authorizationID`, `authorizationVersion`, `authorizationGeneration`, `validatedAt`, `consumptionBinding`, `consumptionContract` |
| `VR` | Phase 7 Authorization Validation Result | `representationVersion`, `outcome`, `reference`, `failure` |
| `FAIL` | Phase 7 Failure | `reason`, `field`, `limit` |

This inventory contains 153 fields and therefore requires at least 1,377 named
per-field cases before the transition and invariant cases below. Parameterized
test implementations MAY generate those cases, but discovery or generated test
reporting MUST identify each field/family pair independently.

## 4. Positive lifecycle matrix

| ID | Input | Required result |
|---|---|---|
| P7-POS-001 | Exact `requireConfirmation` Decision | One Requirement with `humanConfirmationRequired`; Decision unchanged |
| P7-POS-002 | Exact `allow` Decision retaining `requireConfirmation` obligation | Same Requirement kind and lifecycle semantics; Decision unchanged |
| P7-POS-003 | Exact prospective values and genuine boundary | Exact Prospective Authorization Binding |
| P7-POS-004 | Exact Requirement, prospective binding, and valid Challenge interval | Exact Challenge Binding and Challenge |
| P7-POS-005 | Presentation Facts derived twice from equal input | Exactly equal facts and ordering |
| P7-POS-006 | Restricted Host presents every fact | Exact Presentation Evidence |
| P7-POS-007 | Exact authenticated affirmative response | Exact Authority Evidence and affirmative Artifact |
| P7-POS-008 | Artifact plus independent matching Context | Exact Eligibility |
| P7-POS-009 | Eligibility plus every exact frozen issuance input | Phase 7 Authorization followed by final binding and complete Issuance Output |
| P7-POS-010 | Authorization, final binding, independent Context, genuine boundary, live explicit time | Successful Validation Result and exact Reference |
| P7-POS-011 | Repeat P7-POS-008 100 times | Every result exactly equal; no mutation or consumption |
| P7-POS-012 | Repeat P7-POS-010 100 times | Every result exactly equal; no mutation or consumption |
| P7-POS-013 | Valid Artifact checked after Challenge expiry but before Confirmation and Authorization expiry | Success; Challenge liveness is not re-required |
| P7-POS-014 | Empty exact Resource scope for a resource-free operation | Success with no Resource authority |
| P7-POS-015 | Capability and Resource set inputs in every permutation | One normalized exact result |

## 5. Trigger and Decision matrix

| ID | Case | Required result |
|---|---|---|
| P7-TRIGGER-001 | `requireConfirmation` outcome | Requirement derives |
| P7-TRIGGER-002 | `allow` plus exact retained confirmation obligation | Requirement derives |
| P7-TRIGGER-003 | Compare both trigger paths after derivation | Same kind, Challenge, Artifact, validation, and issuance algorithms |
| P7-TRIGGER-004 | `deny` | No Requirement; `decisionIneligible` |
| P7-TRIGGER-005 | ordinary `allow` without confirmation obligation | No Requirement; `decisionIneligible` |
| P7-TRIGGER-006 | indeterminate or structurally rejected evaluation | No Requirement or controlled successor |
| P7-TRIGGER-007 | mutate outcome after Requirement construction | Reject `policyMismatch` |
| P7-TRIGGER-008 | replace `requireConfirmation` Decision with synthesized `allow` | Reject `policyMismatch` |
| P7-TRIGGER-009 | remove or duplicate retained confirmation obligation | Reject exact Decision or obligation continuity |
| P7-TRIGGER-010 | retain an additional supported obligation | Confirmation satisfies only confirmation; other obligation is enforced |
| P7-TRIGGER-011 | retain unsupported `requireAuditEvent` | Issuance rejects `obligationUnsatisfied` |

## 6. Authority and identity matrix

| ID | Mutation or attack | Required result |
|---|---|---|
| P7-AUTHORITY-001 | Genuine Confirmation Authority, same boundary and ceiling | Success |
| P7-AUTHORITY-002 | Authentication Authority substituted | `confirmationAuthorityMismatch` |
| P7-AUTHORITY-003 | Successful authentication with no Confirmation Authority | `confirmationAuthorityMissing` |
| P7-AUTHORITY-004 | Same component explicitly holds both roles but exact role evidence supplied | Success; roles remain distinct |
| P7-AUTHORITY-005 | Co-location inferred without explicit role configuration | Reject |
| P7-AUTHORITY-006 | Parallel boundary with identical descriptive state | `hostAuthorityMismatch` |
| P7-AUTHORITY-007 | Reconstructed or artifact-derived boundary | `hostAuthorityMismatch` |
| P7-AUTHORITY-008 | Different Host domain | `hostAuthorityMismatch` |
| P7-AUTHORITY-009 | Broader or different entitlement ceiling | `confirmationAuthorityMismatch` |
| P7-AUTHORITY-010 | Wrong role fact class | `confirmationAuthorityMismatch` |
| P7-AUTHORITY-011 | Authority Evidence expired at `confirmedAt` | Reject; exclusive expiry |
| P7-AUTHORITY-012 | Authority Evidence begins exactly at `confirmedAt` | Success if all other checks pass |
| P7-AUTHORITY-013 | Model-supplied Authority Evidence lookalike | No controlled Artifact |
| P7-IDENTITY-001 | Exact subject, tenant, session, delegation | Success |
| P7-IDENTITY-002 | Subject substitution | `subjectMismatch` |
| P7-IDENTITY-003 | Tenant substitution | `tenantMismatch` |
| P7-IDENTITY-004 | Session substitution or session-independence swap | `sessionMismatch` |
| P7-IDENTITY-005 | Delegation insertion, removal, or substitution | `delegationMismatch` |
| P7-IDENTITY-006 | Third-party, administrator, role, quorum, or delegated confirmer | Reject exact-subject requirement |

## 7. Response and presentation matrix

| ID | Case | Required result |
|---|---|---|
| P7-RESPONSE-001 | Explicit authenticated `affirmative` | Artifact construction eligible |
| P7-RESPONSE-002 | `nonAffirmative` | `confirmationDeclined`; terminal Host workflow state; no Artifact |
| P7-RESPONSE-002A | Host attempts to reuse a Challenge after its retained decline result | Host integration blocks reuse and requires a new Challenge; core claims no durable state |
| P7-RESPONSE-003 | absent response | No Artifact; `missingField` where a response transition was attempted |
| P7-RESPONSE-004 | unknown token or wrong case | `invalidResponse` |
| P7-RESPONSE-005 | silence | No Artifact |
| P7-RESPONSE-006 | timeout | No Artifact |
| P7-RESPONSE-007 | display or dismissal only | No Artifact |
| P7-RESPONSE-008 | generic click or navigation | No Artifact |
| P7-RESPONSE-009 | prior activity or prior confirmation | No Artifact |
| P7-RESPONSE-010 | authentication or session continuation only | No Artifact |
| P7-RESPONSE-011 | Model output claims approval | No Artifact |
| P7-RESPONSE-012 | unrelated Host state or default selection | No Artifact |
| P7-RESPONSE-013 | response bound to another Challenge Identity | `challengeMismatch` |
| P7-RESPONSE-014 | response bound to same ID/different Challenge content | `challengeMismatch` |
| P7-PRESENTATION-001 | Exact all-required Presentation Facts | Evidence construction succeeds |
| P7-PRESENTATION-002 | Omit each Presentation Facts field in turn | `presentationMismatch` or earlier structural reason |
| P7-PRESENTATION-003 | Substitute, summarize, or truncate each fact | `presentationMismatch` |
| P7-PRESENTATION-004 | Reorder display while exact facts remain bound | Allowed; display order non-authoritative |
| P7-PRESENTATION-005 | Reorder controlled set/tuple incorrectly | Normalize sets; reject tuple change |
| P7-PRESENTATION-006 | Model label replaces Tool title or summary | `presentationMismatch` |
| P7-PRESENTATION-007 | Presentation Evidence uses wrong subject/domain/Challenge | Reject exact corresponding mismatch |
| P7-PRESENTATION-008 | Completeness token unknown or interaction not binary | `presentationMismatch` |
| P7-PRESENTATION-009 | Raw prompt, argument, credential, secret, document, or tool output injected | Reject and prove no leakage |

## 8. Time and boundary matrix

| ID | Exact values | Required result |
|---|---|---|
| P7-TIME-001 | `confirmedAt == challengeIssuedAt` | Success; issuance inclusive |
| P7-TIME-002 | `confirmedAt == challengeExpiresAt - 1` | Success |
| P7-TIME-003 | `confirmedAt == challengeExpiresAt` | `challengeExpired` |
| P7-TIME-004 | `confirmedAt < challengeIssuedAt` | `invalidTimeOrder` |
| P7-TIME-005 | Challenge duration 1 second | Success |
| P7-TIME-006 | Challenge duration 300 seconds | Success |
| P7-TIME-007 | Challenge duration 0 | `invalidTimeOrder` |
| P7-TIME-008 | Challenge duration 301 seconds | `limitExceeded`, `challengeLifetime`, limit 300 |
| P7-TIME-009 | `presentedAt == challengeIssuedAt` | Success |
| P7-TIME-010 | `presentedAt == confirmedAt` | Success |
| P7-TIME-011 | presentation before issue or after confirmation | `invalidTimeOrder` |
| P7-TIME-012 | Confirmation duration 1 second | Success at `confirmedAt` only before expiry |
| P7-TIME-013 | Confirmation duration 3,600 seconds | Success |
| P7-TIME-014 | Confirmation duration 0 | `invalidTimeOrder` |
| P7-TIME-015 | Confirmation duration 3,601 seconds | `limitExceeded`, `confirmationLifetime`, limit 3,600 |
| P7-TIME-016 | confirmation validation at `confirmedAt` | Success when it equals prospective issuance time |
| P7-TIME-017 | validation at `confirmationExpiresAt` | `confirmationExpired` |
| P7-TIME-018 | prospective issuance time differs from confirmation Context validation time | `prospectiveAuthorizationMismatch` |
| P7-TIME-019 | Challenge expires after prospective issuance time, but confirmation occurs no later than issuance | Success; later Challenge expiry is independently permitted |
| P7-TIME-019A | Confirmation occurs after prospective issuance time while Challenge is still live | `invalidTimeOrder`; a new Challenge and prospective binding are required |
| P7-TIME-020 | Authorization expiry equals Confirmation expiry | Success; upper boundary inclusive |
| P7-TIME-021 | Authorization expiry exceeds Confirmation expiry | `invalidTimeOrder` |
| P7-TIME-022 | Timely Artifact validated after Challenge expiry | Success if every other interval is live |
| P7-TIME-022A | After Challenge expiry, mutate the timely Artifact or another still-active bound | Reject the mutation; Challenge expiry does not mask other checks |
| P7-TIME-023 | New response after Challenge expiry | No Artifact; `challengeExpired` |
| P7-TIME-024 | Intent, Context, or applicable attestation expires before Challenge/Confirmation/Authorization | Reject `freshnessInvalid` |
| P7-TIME-025 | issuance equals evaluation time | Success |
| P7-TIME-026 | issuance exactly at maximum evaluation-age bound | Success |
| P7-TIME-027 | issuance one second beyond maximum evaluation age | `freshnessInvalid` |
| P7-TIME-028 | issuance before evaluation | `invalidTimeOrder` |
| P7-TIME-029 | explicit epoch second 0 where ordering remains valid | Success |
| P7-TIME-030 | explicit epoch second 4,102,444,800 where ordering remains valid | Success |
| P7-TIME-031 | epoch value outside frozen range or arithmetic overflow | Reject before arithmetic |

## 9. Structural equality and non-circularity matrix

| ID | Case | Required result |
|---|---|---|
| P7-EQUALITY-001 | Equal complete values with distinct construction instances | Equal |
| P7-EQUALITY-002 | Same Challenge ID, mutated prospective field | Reject |
| P7-EQUALITY-003 | Same Confirmation ID, mutated Artifact field | Reject |
| P7-EQUALITY-004 | Same Authorization ID, mutated confirmation extension | Reject |
| P7-EQUALITY-005 | Same canonicalization-v1 bytes, different Tool Definition or Schema | Reject |
| P7-EQUALITY-006 | Same policy outcome/scope, different reasons, matches, obligations, or content | Reject |
| P7-EQUALITY-007 | Narrow or broad “semantically equivalent” Resource/Capability set | Reject exact scope |
| P7-STRUCTURE-001 | Add unknown field to each artifact in turn | `unknownField` before semantic checks |
| P7-STRUCTURE-002 | Duplicate each field in turn | `duplicateField` before semantic checks |
| P7-STRUCTURE-003 | Omit each required field in turn | `missingField` |
| P7-STRUCTURE-004 | Wrong typed-family `v1` used in a version field | `unsupportedRepresentationVersion` |
| P7-NONCIRCULAR-001 | Inspect dependency graph from type metadata | Directed acyclic graph |
| P7-NONCIRCULAR-002 | Attempt Challenge Binding with response/post-response field | Reject unknown/prohibited structure |
| P7-NONCIRCULAR-003 | Attempt Artifact Binding with issued Authorization/final binding | Reject unknown/prohibited structure |
| P7-NONCIRCULAR-004 | Attempt Phase 7 Authorization containing final binding | Reject unknown/prohibited structure |
| P7-NONCIRCULAR-005 | Attempt final binding before Authorization exists | No controlled constructor output |
| P7-NONCIRCULAR-006 | Final binding contains exact non-recursive Authorization and repeated fields | Success |
| P7-NONCIRCULAR-007 | Any direct or transitive cycle in malformed fixture | Reject `artifactMismatch` or structural failure |

## 10. Limit, ordering, and identifier matrix

| ID | Case | Required result |
|---|---|---|
| P7-LIMIT-001 | Every Phase 7 identifier at 1 octet | Success |
| P7-LIMIT-002 | Every Phase 7 identifier at 64 octets | Success |
| P7-LIMIT-003 | Empty or 65-octet identifier | `invalidIdentifier` |
| P7-LIMIT-004 | Uppercase, Unicode, dot, edge hyphen, whitespace, control, or invalid byte | `invalidIdentifier` |
| P7-LIMIT-005 | Aggregate Challenge Binding members exactly 282 | Success |
| P7-LIMIT-006 | Aggregate member 283 | `limitExceeded` before construction |
| P7-LIMIT-007 | Phase 7-owned nesting exactly 8 | Success when structurally valid |
| P7-LIMIT-008 | Phase 7-owned nesting 9 | `limitExceeded` |
| P7-LIMIT-009 | Maximum-sized Issuance Output with exactly 3,024 Phase 7 nodes | Success |
| P7-LIMIT-010 | Malformed root with 3,025 Phase 7 nodes | `limitExceeded` before semantic inspection |
| P7-LIMIT-011 | Capability count 1 and 8 | Success |
| P7-LIMIT-012 | Capability count 0 or 9 | Reject per contract/frozen scope rules |
| P7-LIMIT-013 | Resource count 0 and 16 | Success when operation semantics match |
| P7-LIMIT-014 | Resource count 17 | `limitExceeded` |
| P7-LIMIT-015 | Reason count 1 and 128 | Success |
| P7-LIMIT-016 | Reason count 0 or 129 | Reject |
| P7-LIMIT-017 | Obligation count 0 and 128 | Success |
| P7-LIMIT-018 | Obligation count 129 | Reject |
| P7-ORDER-001 | Every Capability permutation | Same ASCII-ordered set |
| P7-ORDER-002 | Every Resource permutation | Same ASCII-ordered set |
| P7-ORDER-003 | Duplicate Capability or Resource | Reject, never silently deduplicate at scope input |
| P7-ORDER-004 | Reasons out of frozen order | Normalize valid unique input or reject malformed controlled fixture; controlled result is frozen order |
| P7-ORDER-005 | Obligations out of frozen order | Normalize valid unique input or reject malformed controlled fixture; controlled result is frozen order |
| P7-ORDER-006 | Response tuple reversed, duplicated, omitted, or extended | Reject |

## 11. Version and compatibility matrix

| ID | Case | Required result |
|---|---|---|
| P7-VERSION-001 | Every family uses its exact typed `v1` | Success |
| P7-VERSION-002 | Absent or zero semantic version | Reject |
| P7-VERSION-003 | Unknown semantic version | `unsupportedSemanticVersion` |
| P7-VERSION-004 | Unknown artifact representation version, each artifact in turn | `unsupportedRepresentationVersion` |
| P7-VERSION-005 | Typed `v1` from another family | `unsupportedRepresentationVersion` |
| P7-VERSION-006 | Validator supports only a future version | v1 input rejects; no negotiation |
| P7-VERSION-007 | v1 validator receives future version | Reject; no downgrade |
| P7-COMPATIBILITY-001 | Frozen Phase 6 valid Authorization under Phase 6 validator | Frozen behavior unchanged |
| P7-COMPATIBILITY-002 | Frozen Phase 6 issuer receives confirmation Decision | Frozen rejection unchanged |
| P7-COMPATIBILITY-003 | Phase 7 Authorization supplied to Phase 6 validator | Reject wrong representation |
| P7-COMPATIBILITY-004 | Phase 6 Authorization wrapped after issuance with confirmation | Reject; no upgrade-in-place |
| P7-COMPATIBILITY-005 | Phase 7 Authorization stripped to frozen-looking fields | Reject; no downgrade |
| P7-COMPATIBILITY-006 | Canonicalization-v1 vector suite | Exact frozen bytes unchanged |

## 12. Scope, policy, issuance, and obligation matrix

| ID | Mutation | Required result |
|---|---|---|
| P7-SCOPE-001 | Exact recomputed Capability and Resource scope | Success |
| P7-SCOPE-002 | Add one Capability at any stage | `scopeMismatch` |
| P7-SCOPE-003 | Remove one required Capability | `scopeMismatch` |
| P7-SCOPE-004 | Add one Resource | `scopeMismatch` |
| P7-SCOPE-005 | Remove one operation Resource | `scopeMismatch` |
| P7-SCOPE-006 | Empty Resource interpreted as wildcard | Reject |
| P7-SCOPE-007 | Substitute equal-count different members | `scopeMismatch` |
| P7-ISSUANCE-001 | Exact Eligibility and every frozen check | Success |
| P7-ISSUANCE-002 | Mutate each frozen Authorization Binding field in turn | Reject corresponding frozen or Phase 7 mismatch |
| P7-ISSUANCE-003 | Registry/Tool Definition/Schema substitution | Reject |
| P7-ISSUANCE-004 | Proposal Assessment/Intent/Context/lineage substitution | Reject |
| P7-ISSUANCE-005 | Policy Snapshot/Definition/Decision/reason/match/obligation substitution | `policyMismatch` |
| P7-ISSUANCE-006 | Authorization identity, generation, lifetime, freshness, replay, or Consumption mutation | `prospectiveAuthorizationMismatch` |
| P7-ISSUANCE-007 | Use Eligibility for second different prospective Authorization | Reject |
| P7-ISSUANCE-008 | Construct final binding before Authorization | No output |
| P7-ELIGIBILITY-001 | Exact validator-produced Eligibility and matching prospective values | Confirmed issuance may continue to its independent frozen checks |
| P7-ELIGIBILITY-002 | Caller-constructed Eligibility lookalike | No controlled issuance |
| P7-ELIGIBILITY-003 | Mutate Requirement, Challenge, Artifact, prospective binding, or validation time | Reject exact Eligibility continuity |
| P7-ELIGIBILITY-004 | Reuse Eligibility for a second Authorization identity or renewal | Reject |
| P7-ELIGIBILITY-005 | Treat Eligibility as Authorization or execution authority | No such transition exists |
| P7-OBLIGATION-001 | Exact confirmation Requirement satisfied | Confirmation precondition satisfied only |
| P7-OBLIGATION-002 | Remove confirmation obligation from allow-path Decision after response | `policyMismatch` |
| P7-OBLIGATION-003 | Mutate maximum evaluation age | `policyMismatch` or `freshnessInvalid` by precedence |
| P7-OBLIGATION-004 | Unsatisfied complete-Influence obligation | `obligationUnsatisfied` |
| P7-OBLIGATION-005 | Single-use obligation | Retain `atomicSingleUseRequired`; no Consumption |
| P7-OBLIGATION-006 | Audit obligation | `obligationUnsatisfied`; no audit behavior inferred |
| P7-OBLIGATION-007 | Unknown, duplicate, weakened, or removed obligation | Reject fail closed |

## 13. Validation Context and final-binding matrix

| ID | Case | Required result |
|---|---|---|
| P7-CONTEXT-001 | Exact independently retained Confirmation Context | Eligibility succeeds |
| P7-CONTEXT-002 | Copy each expectation from Artifact under validation | Integration non-conforming; substitution test must detect |
| P7-CONTEXT-003 | Mutate each Confirmation Context field | Reject exact expectation |
| P7-CONTEXT-004 | Missing genuine boundary | `requiredFacilityUnavailable` or `hostAuthorityMismatch` by availability state |
| P7-CONTEXT-005 | Exact independent Phase 7 Authorization Context | Validation succeeds |
| P7-CONTEXT-006 | Copy Context from Authorization/final binding | Integration non-conforming |
| P7-CONTEXT-007 | Supply caller-expected final binding | It is ignored as authority or API disallows it; validator reconstructs independently |
| P7-CONSUMPTION-BINDING-001 | Reconstructed binding equals submitted complete binding | Success |
| P7-CONSUMPTION-BINDING-002 | Mutate each final-binding field | `consumptionBindingMismatch` |
| P7-CONSUMPTION-BINDING-003 | Reuse IDs with different complete content | Reject complete equality |
| P7-CONSUMPTION-BINDING-004 | Omit Challenge or Artifact binding | Reject |
| P7-CONSUMPTION-BINDING-005 | Repeated fields disagree with controlling Authorization/prospective values | Reject |
| P7-CONSUMPTION-BINDING-006 | Same complete binding validated repeatedly | Same result; never consumed |

## 14. Replay, Consumption, and boundary matrix

| ID | Case | Required result |
|---|---|---|
| P7-REPLAY-001 | Reuse Challenge ID with changed Binding | Reject |
| P7-REPLAY-002 | Reuse Confirmation ID with changed Artifact | Reject |
| P7-REPLAY-003 | Reuse descriptive Authorization/replay/Consumption IDs with changed state | Reject complete equality |
| P7-REPLAY-004 | Reuse Artifact for changed request | Reject |
| P7-REPLAY-005 | Reuse Artifact for renewal generation | Reject |
| P7-REPLAY-006 | Retry after `nonAffirmative` using same Challenge ID | Reject; new Challenge required |
| P7-REPLAY-007 | Retry with new Challenge and unchanged prospective operation | Eligible after new affirmative response |
| P7-PURITY-001 | Confirmation Validation repeated | Equal output, no state mutation |
| P7-PURITY-002 | Authorization Validation repeated | Equal output, no state mutation |
| P7-PURITY-003 | Concurrent Validation calls | Equal outputs; no reservation or used flag |
| P7-PURITY-004 | Inspect validator implementation for mutation, reservation, or first-use branching | None present; any such behavior is non-conforming |
| P7-CONSUMPTION-001 | Successful Validation with no Consumption facility | Structural success allowed; Execution remains blocked |
| P7-CONSUMPTION-002 | Failed, missing, duplicate, indeterminate, non-atomic, or wrong-binding future Consumption | No protected side effect |
| P7-CONSUMPTION-003 | Inspect core for store, used flag, reservation, or mutation | None present |
| P7-BOUNDARY-001 | Search production dependency graph for tool invocation/Executor | None reachable |
| P7-BOUNDARY-002 | Search for persistence, network, cryptography, audit, or clock read | None introduced by Phase 7 |
| P7-BOUNDARY-003 | Successful Artifact alone | Cannot produce Execution |
| P7-BOUNDARY-004 | Successful Eligibility alone | Cannot produce Execution |
| P7-BOUNDARY-005 | Successful Authorization Validation alone | Cannot produce Execution |

## 15. Failure precedence and privacy matrix

| ID | Case | Required result |
|---|---|---|
| P7-FAIL-CLOSED-001 | Unknown plus duplicate plus semantic mismatch | `unknownField` according to precedence |
| P7-FAIL-CLOSED-002 | Duplicate plus missing plus version mismatch | `duplicateField` according to precedence |
| P7-FAIL-CLOSED-003 | Missing plus version mismatch | `missingField` according to precedence |
| P7-FAIL-CLOSED-004 | Limit plus version mismatch | `limitExceeded` according to precedence |
| P7-FAIL-CLOSED-004A | Limit plus unknown-field mismatch | `limitExceeded` before field-content inspection |
| P7-FAIL-CLOSED-005 | Version plus identity mismatch | Version reason according to precedence |
| P7-FAIL-CLOSED-006 | Authority plus response plus time mismatch | Authority reason according to precedence |
| P7-FAIL-CLOSED-007 | Response plus time mismatch | `invalidResponse` |
| P7-FAIL-CLOSED-008 | Time plus policy mismatch | Time reason |
| P7-FAIL-CLOSED-009 | Policy plus scope mismatch | `policyMismatch` |
| P7-FAIL-CLOSED-010 | Scope plus prospective mismatch | `scopeMismatch` |
| P7-FAIL-CLOSED-011 | Prospective plus final-binding mismatch | `prospectiveAuthorizationMismatch` |
| P7-FAIL-CLOSED-012 | Any failure | No partial controlled successor |
| P7-PRIVACY-001 | Inject raw prompt sentinel into rejected input | Sentinel absent from reason, field, description, and result |
| P7-PRIVACY-002 | Repeat for document, tool output, raw argument, credential, secret, ID text, evidence payload | Every sentinel absent |
| P7-PRIVACY-003 | Every stable reason | Only closed reason, optional safe field, and optional public limit returned |
| P7-PRIVACY-004 | Multiple failures | Exactly one primary reason; no diagnostic aggregation leaks data |
| P7-PRIVACY-005 | Successful controlled artifacts | No prohibited raw content retained by Phase 7-owned fields |

## 16. Stable-reason coverage

Each stable reason MUST have at least one direct named test. Tests in earlier
sections MAY satisfy the requirement when the test asserts the exact reason.

| Reason | Minimum direct fixture |
|---|---|
| `unknownField` | Unknown field in Challenge Binding |
| `duplicateField` | Duplicate `challengeID` occurrence |
| `missingField` | Missing `confirmationID` |
| `limitExceeded` | 301-second Challenge |
| `unsupportedSemanticVersion` | Unknown Phase 7 semantic version |
| `unsupportedRepresentationVersion` | Unknown Artifact version |
| `invalidIdentifier` | 65-octet Challenge Identity |
| `invalidRequirement` | Wrong Requirement kind |
| `decisionIneligible` | Deny Decision |
| `obligationUnsatisfied` | Audit obligation |
| `hostAuthorityMismatch` | Parallel boundary |
| `confirmationAuthorityMissing` | No Confirmation Authority evidence |
| `confirmationAuthorityMismatch` | Authentication Authority substituted |
| `subjectMismatch` | Different subject |
| `tenantMismatch` | Different tenant |
| `sessionMismatch` | Different session state |
| `delegationMismatch` | Delegation insertion/removal |
| `challengeMismatch` | Same ID/different Challenge Binding |
| `artifactMismatch` | Same ID/different Artifact Binding |
| `invalidResponse` | Unknown response token |
| `confirmationDeclined` | Exact `nonAffirmative` response |
| `presentationMismatch` | Omitted required Presentation Fact |
| `invalidTimeOrder` | Confirmation before Challenge issuance |
| `challengeExpired` | Response exactly at Challenge expiry |
| `confirmationExpired` | Validation exactly at Confirmation expiry |
| `freshnessInvalid` | Beyond maximum evaluation age |
| `policyMismatch` | Policy content substitution |
| `scopeMismatch` | Capability broadening |
| `prospectiveAuthorizationMismatch` | Authorization generation mutation |
| `consumptionBindingMismatch` | Final binding Artifact mutation |
| `independentExpectationMismatch` | Expected Confirmation Identity mutation |
| `requiredFacilityUnavailable` | Required independent retained input unavailable |

## 17. Cross-language differential suite

Swift and Rust implementations MUST execute the same neutral fixture corpus and
produce an implementation-independent report containing:

- test identifier;
- success or failure;
- every controlled field expressed through the test harness's typed tree;
- normalized collection order;
- stable reason, safe field, and optional limit; and
- proof that no partial artifact was returned.

The neutral fixture corpus is test data only and is not a production wire
format. Every case in Sections 2–16 MUST appear. Byte-for-byte comparison is
required only for the frozen canonicalization-v1 vectors; every Phase 7
comparison is typed structural comparison.

## 18. Completion gate

Phase 7 implementation validation is incomplete unless:

1. all 1,377 per-field family cases are discovered and pass;
2. every named transition, invariant, boundary, privacy, and stable-reason test
   above is discovered and passes;
3. every P7 invariant maps to at least one negative test;
4. no test is skipped by platform conditional;
5. no assertion is weakened to accept partial or normalized-away mismatch;
6. the frozen Phase 1–6 suite and canonical bytes remain unchanged; and
7. the implementation introduces none of the excluded facilities.
