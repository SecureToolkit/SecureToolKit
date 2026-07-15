# Invariant Test Matrix Through Phase 5

Phase 4 constructs authenticated intent/context and explicit lineage inputs for
future policy. “Structurally supported” means the API preserves a later
invariant; it does not claim policy, confirmation, authorization, cryptographic
attestation, trusted-time, audit-chain, or execution enforcement.

| Invariant | Status through Phase 4 | Evidence or deferral |
|---|---|---|
| INV-001 Models never authorize | Directly strengthened | Raw claims cannot directly construct validated context, intent, host evidence, lineage sets, or `EvaluationInput`; all Phase 4 outputs explicitly grant no authority. Structural checks prohibit decision/authorization/execution creation. Full policy/issuance enforcement: Phases 5–6. |
| INV-002 Authorization originates in authenticated host context | Authenticated-input boundary implemented | `SecurityContext` and `UserIntentEnvelope` have no public initializer and require exact-role host evidence. Host validators are authority-sensitive integration paths; cryptographic caller/evidence authentication and authorization issuance remain Phase 6. |
| INV-003 Missing policy is denial | Directly covered | Exact lookup/evaluation of an absent policy ID or unknown version produces deterministic denial with a stable reason. There is no global/default/latest policy. |
| INV-004 Policy evaluation is deterministic | Directly covered | The stateless evaluator consumes one explicit immutable snapshot/input, evaluates every bounded rule, normalizes unordered conditions, and sorts matches/reasons/obligations. |
| INV-005 Unknown content fails closed | Covered for Phase 4 closed types | Unknown versions reject; malformed IDs/windows, wrong/missing attestation facts/roles/scopes, unsupported trust upgrades, duplicate lineage, cycles, missing parents, and limits reject. Unknown provenance/influence remains explicit rather than permissive. |
| INV-006 Approval binds to canonical arguments | Structurally strengthened | Exact intent and `EvaluationInput` retain the complete `CanonicalRequest`; request mutation tests reject. Approval behavior remains Phase 7. |
| INV-007 Authorization binds to the exact request | Structurally strengthened | `EvaluationInput` binds the exact canonical request, lookup reference, intent/context, lineage, time, and renewal. Authorization issuance/verification remains Phase 6. |
| INV-008 Provenance defaults to untrusted | Covered for Phase 4 | Empty provenance is `.unknown`; known sources without evidence are `.untrusted`; registered tool output and host-generated values do not upgrade. Exact-role evidence can only produce record-level `.hostVerified`, blocked by unsupported transformations. |
| INV-009 Authorization expires | Deferred to Phase 6 | Phase 4 implements explicit intent/context/attestation freshness, not authorization lifetime or trusted time. |
| INV-010 Approval and authorization are single use | Deferred to Phases 6–7 | Renewal generation is exact but is not consumption or replay protection. |
| INV-011 Execution requires a valid authorization artifact | Structurally supported | `EvaluationInput` contains no execution/callback API and cannot be passed as authority. Verification remains Phases 6 and 9. |
| INV-012 Execution remains outside SecureToolKit | Covered through Phase 4 | Package and all structural scripts prohibit executable targets, callbacks, endpoints, networking, persistence, and execution methods. |
| INV-013 Capabilities cannot escalate | Policy-decision portion covered | Phase 4 bounds requests by intent and definition maximum. Every matched non-deny rule intersects an explicit ceiling; excess denies and no rule can add or union capability. Authorization issuance remains Phase 6. |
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
| T-013 schema/resource abuse | Closed bounded conditions, exact resource IDs, and no canonical-byte parsing | Argument-to-resource mapping is deliberately deferred |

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
| T-010 Capability escalation | Requested/intended subsets and definition maximum tests; no wildcard/all capabilities | Final policy intersection and resource derivation are Phase 5 |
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

- `Scripts/check_phase1_structure.py` preserves Phase 1 authority and package boundaries.
- `Scripts/check_phase2_structure.py` preserves deterministic registry and non-execution boundaries.
- `Scripts/check_phase3_structure.py` preserves closed schema/canonicalization behavior and the 88 Phase 1–3 test-method baseline while excluding named Phase 4 test files from that historical count.
- `Scripts/check_phase4_structure.py` checks controlled constructors, all Phase 4 public `Sendable` values, exact `EvaluationInput` bindings, bounded collections, complete-influence evidence, trust-transformation guards, the exact 170-test pre-Phase-5 baseline, required ADRs, documentation, and absence of policy, authorization, execution, callback, raw content, secret, clock, randomness, Foundation, serialization, networking, persistence, hashing, and cryptography APIs.
- `Scripts/check_phase5_structure.py` preserves the exact 256-test baseline, controlled
  decision/snapshot construction, closed bounded conditions, full-rule precedence,
  exact bindings, intersection-only scope, and the absence of Phase 6 or I/O behavior.
