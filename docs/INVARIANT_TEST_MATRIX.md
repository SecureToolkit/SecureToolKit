# Invariant Test Matrix Through Phase 6

## RC0.1 additions

| Invariant | Enforcement | Negative regression evidence |
|---|---|---|
| INV-018 exact schema/tool continuity | `ToolDefinition.schemaDefinition`, `CanonicalRequest.toolReference`, exact Phase 3/4 equality | same schema ID/version with different structure; same tool identity with changed metadata |
| INV-019 argument-derived resources | `FieldKind.resourceID`, `CanonicalRequest.boundResources`, exact Phase 4 resource equality | plain string yields no authority; requested/canonical resource mismatch rejects |
| INV-020 capability-bound host authority | `HostCapabilityBoundary`, `HostAuthorityScope`, common-attestation authority, explicit issuance/validation boundary | capability/resource broadening and same-ID/different-boundary substitution reject |
| INV-021 nonempty policy operands | publication validation for every collection predicate | table-driven empty operand regression for all collection predicates |

Phase 6 constructs structural authorization evidence over authenticated input and
deterministic policy. “Structurally supported” does not claim confirmation,
cryptographic authenticity, trusted time, replay storage, atomic consumption,
audit-chain, or execution enforcement.

| Invariant | Status through Phase 4 | Evidence or deferral |
|---|---|---|
| INV-001 Models never authorize | Directly covered | Controlled Phase 4/5 values and `AuthorizationIssuer` are required; proposal/model data has no authorization constructor. |
| INV-002 Authorization originates in authenticated host context | Structurally covered | Issuance requires the exact controlled `EvaluationInput`; host restriction of authority-sensitive APIs and cryptographic authentication remain integration duties. |
| INV-003 Missing policy is denial | Directly covered | Exact lookup/evaluation of an absent policy ID or unknown version produces deterministic denial with a stable reason. There is no global/default/latest policy. |
| INV-004 Policy evaluation is deterministic | Directly covered | The stateless evaluator consumes one explicit immutable snapshot/input, evaluates every bounded rule, normalizes unordered conditions, and sorts matches/reasons/obligations. |
| INV-005 Unknown content fails closed | Covered for Phase 4 closed types | Unknown versions reject; malformed IDs/windows, wrong/missing attestation facts/roles/scopes, unsupported trust upgrades, duplicate lineage, cycles, missing parents, and limits reject. Unknown provenance/influence remains explicit rather than permissive. |
| INV-006 Approval binds to canonical arguments | Structurally strengthened | Exact intent and `EvaluationInput` retain the complete `CanonicalRequest`; request mutation tests reject. Approval behavior remains Phase 7. |
| INV-007 Authorization binds to the exact request | Directly covered | Artifact and replay scope retain the complete canonical request; canonical mutation validation rejects. |
| INV-008 Provenance defaults to untrusted | Covered for Phase 4 | Empty provenance is `.unknown`; known sources without evidence are `.untrusted`; registered tool output and host-generated values do not upgrade. Exact-role evidence can only produce record-level `.hostVerified`, blocked by unsupported transformations. |
| INV-009 Authorization expires | Structurally covered | Inclusive issue/exclusive expiry, 3,600-second ceiling, bound-input expiries, and explicit-time boundary tests. Trusted time is absent. |
| INV-010 Approval and authorization are single use | Contract only | Authorization always carries replay/consumption identity and `atomicSingleUseRequired`; no storage or consumption enforcement exists. Approval remains Phase 7. |
| INV-011 Execution requires a valid authorization artifact | Structurally supported | `EvaluationInput` contains no execution/callback API and cannot be passed as authority. Verification remains Phases 6 and 9. |
| INV-012 Execution remains outside SecureToolKit | Covered through Phase 4 | Package and all structural scripts prohibit executable targets, callbacks, endpoints, networking, persistence, and execution methods. |
| INV-013 Capabilities cannot escalate | Directly covered | Issuance recomputes definition/intent/request/policy intersection and exact equality; resource intersection excludes definition only by contract. |
| INV-014 Tool identity is unambiguous and version-bound | Covered through input binding | Phase 2 exact lookup and Phase 3 canonical identity remain; Phase 4 exact/bounded intent and `EvaluationInput` reject tool/version/snapshot/definition/request substitution. |
| INV-015 Audit events are tamper-evident | Deferred to Phase 8 | Phase 4 adds no audit event or integrity chain. |
| INV-016 Audit minimizes sensitive content | Structurally strengthened | Phase 4 stores privacy-safe evidence IDs, never raw prompts/documents, credentials, or secrets. Errors expose only reason, safe field, and public limit. Audit behavior remains Phase 8. |
| INV-017 Required security facilities never silently downgrade | Covered for Phase 4 facilities | Missing/wrong/stale evidence, unsupported trust transformation, unattested complete influence, time unavailability, mismatch, and limits throw without partial `EvaluationInput`; no fallback to untrusted-as-trusted or complete. |

## Threat coverage added in Phase 5

| Threat | Phase 5 evidence | Residual boundary |
|---|---|---|
| T-001/T-002 prompt injection | Raw/model content cannot enter the closed predicate vocabulary or create an allow; provenance/influence facts remain explicit | Policy administrator and host collectors can still be wrong or compromised |
| T-003/T-011 tool confusion/substitution | Exact tool, definition, registry snapshot, policy snapshot, and complete input bindings | No cryptographic snapshot authenticity or revocation |
| T-004 confused deputy | Exact subject, tenant, session, delegation, intent, capability, and resource facts are policy-visible | Host authentication and entitlement claims remain host responsibilities |
| T-006 TOCTOU | Decision retains exact immutable policy/input and explicit evaluation time | No trusted clock, issuance revalidation, or atomic consumption until Phase 6 |
| T-009/T-010 escalation | Non-deny ceilings intersect every requested capability/resource; empty is never wildcard | Incorrect policy can still be overly broad within input bounds |
| T-012 malicious tool output | Tool/model output remains visible provenance/influence and can drive deny/confirmation | Omitted lineage or collection boundary cannot be detected |
| T-013 schema/resource abuse | Closed bounded conditions, exact IDs derived only from reviewed `resourceID` schema nodes, and no canonical-byte parsing | Incorrect host schema classification remains possible |

## Phase 6 negative-test groups

- Controlled authority: allow is not authorization, issuer-only construction,
  deny/confirmation/unsupported obligations, and no public controlled initializer.
- Exact binding: decision, input, canonical request, tool, registry, policy,
  subject, tenant, session, delegation, version, and renewal generation mutation.
- Scope: deterministic ordering, duplicates, syntax/count limits, capability and
  resource mismatch, equality, and intersection-only issuance.
- Lifetime: zero/over-limit maximum, issue/expiry boundaries, bound-input expiry,
  future/expired validation, and explicit-time determinism.
- Replay/consumption: exact identities and scope, mandatory contract, repeatable
  non-consuming validation, equality/inequality, privacy, `Sendable`, and
  `Hashable` behavior.

## Phase 5 negative-test groups

- Identity/publication: exact syntax/version, duplicates, atomic publication,
  deterministic ordering, exact lookup, retirement, successors, and limits.
- Evaluation: no-match/missing/unknown/retired denial, complete precedence matrix,
  strict indeterminate propagation, stable reasons/matches, and exact bindings.
- Scope/context: tool metadata, identity, session/delegation, unordered assurance,
  methods, intersection-only capabilities/resources, time, and renewal.
- Lineage/conditions: provenance record trust (not content truth), transformations,
  separate influence boundaries/kinds, `all`/`any` truth tables, permutations,
  obligations as inert declarations, and complexity limits.

## Threat coverage added in Phase 4

| Threat | Phase 4 evidence | Residual boundary |
|---|---|---|
| T-001 Direct prompt injection | Controlled context/intent/attestation values; no semantic or wildcard intent; model claim cannot validate itself | Host must restrict authority-sensitive validators; Phase 5 policy quality remains decisive |
| T-002 Indirect prompt injection | Separate influence records, parent validation, explicit boundary-local completeness, unknown default | Host can omit unseen influence/boundary; high-risk policy must treat unknown conservatively |
| T-004 Confused deputy | Exact subject, tenant, session, structured intent, request, renewal, capability, and resource checks | Incorrect host authentication/delegation data remains outside the core guarantee |
| T-006 TOCTOU | Explicit validity and evaluation time; freshness rechecked at complete input construction | No trusted clock, revocation, external resource precondition, or authorization-time validation yet |
| T-009 Privilege escalation | Least-authority fact roles and exact attestation scope; separately attested delegation | Host authority publication is structural, not cryptographically authenticated |
| T-010 Capability escalation | Definition, host-authority, requested, intended, canonical-resource, and policy intersection tests; no wildcard/all capabilities | Host capability distribution remains an integration duty |
| T-012 Malicious tool output | Tool output remains untrusted provenance/influence without exact evidence; transport does not upgrade content | Host pipelines may lose lineage; future policy must use the evidence conservatively |

## Phase 4 negative-test groups

- Host authority: empty/duplicate roles, issuer mismatch, fact-role mismatch,
  unconfigured role, duplicate attestations, exact time boundaries, malformed
  validity, and identifier/time bounds.
- Security context and intent: controlled construction, assurance explicitness,
  method bounds/order, delegation evidence, exact/bounded target, capability and
  resource scope, session independence, subject/tenant/session evidence,
  freshness, renewal, unsafe display text, and unknown versions.
- Provenance: unknown default, model/tool/host-generated untrusted defaults,
  exact-role upgrade, wrong/stale/scope evidence, transformation propagation
  blocks, duplicates, ordering, and limits.
- Influence: empty unknown versus empty complete, collector requirement,
  partial/unknown distinction, separate boundaries, duplicates, missing/cross
  parents, cycles, provenance references, ordering, node/edge bounds, and
  influence absent from canonical arguments.
- Evaluation input: exact request/tool mutation, subject/tenant/session mismatch,
  requested capability/resource excess, renewal, freshness recheck, lineage
  scope, deterministic permutations/equality, attestation order, and `Sendable`.

## Structural guarantees

### RC0.2 traceability

| Invariant | Enforcement | Named regression evidence |
|---|---|---|
| INV-022 domain closure | independent boundary at assessment, input, policy, issuance, validation | mixed policy boundary and cross-role boundary rejection |
| INV-023 assessment continuity | exact `ProposalAssessmentReference` through request/input/decision/authorization | cross-proposal and changed-assessment rejection |
| INV-024 exact empty resources | empty host/intent/request/policy/effective sets | resource-free end-to-end and not-wildcard tests |
| INV-025 expected authorization ID | independent validation-context field | cross-authorization substitution rejection |
| INV-026 exact policy content | full snapshot and policy in decision binding | unmatched-rule same-ID substitution rejection |
| INV-027 complete consumption binding | complete structural value returned by validation | reused-ID distinction and repeatable validation |
| INV-028 role-specific authority | exact issuer role, common domain and ceiling | separate-role success plus role/scope/domain negatives |
| INV-029 explicit freshness | bounded obligation and explicit issue time | exact boundary and invalid-value tests |
| INV-030 overflow/aggregate limits | guarded successor and snapshot-wide rule/node limits | max generation and aggregate-limit tests |
| INV-031 bytes versus structure | assessment stays outside v1 bytes | equal bytes with unequal complete requests |

- `Scripts/check_phase1_structure.py` preserves Phase 1 authority and package boundaries.
- `Scripts/check_phase2_structure.py` preserves deterministic registry and non-execution boundaries.
- `Scripts/check_phase3_structure.py` preserves exact schema/resource binding and the 90-test RC0.1 Phase 1–3 baseline.
- `Scripts/check_phase4_structure.py` checks controlled constructors, all Phase 4 public `Sendable` values, exact host authority and `EvaluationInput` bindings, bounded collections, complete-influence evidence, trust-transformation guards, the exact 178-test RC0.1 pre-Phase-5 baseline, required ADRs, documentation, and absence of policy, authorization, execution, callback, raw content, secret, clock, randomness, Foundation, serialization, networking, persistence, cryptographic hashing, and cryptography APIs.
- `Scripts/check_phase5_structure.py` preserves the exact 265-test RC0.1 baseline, controlled
  decision/snapshot construction, closed bounded conditions, full-rule precedence,
  exact bindings, intersection-only scope, and the absence of Phase 6 or I/O behavior.
- `Scripts/check_phase6_structure.py` preserves the historical 372-test RC0.1 baseline, sole
  issuer construction, immutable controlled authorization values, visible
  intersection proof, explicit validation time, single-use contract, required
  ADRs/example, and absence of execution, callback, persistence, networking,
  hashing, cryptography, trust store, ambient time, randomness, and Phase 7 behavior.
