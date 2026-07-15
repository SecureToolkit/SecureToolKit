# Invariant Test Matrix Through Phase 3

Phase 3 implements registry identity, strict validation of host-parsed structured values, and canonical request generation. “Structurally supported” means the API avoids precluding an invariant; it does not claim later policy, authorization, confirmation, audit, or execution enforcement.

| Invariant | Status through Phase 3 | Evidence or deferral |
|---|---|---|
| INV-001 Models never authorize | Structurally supported | Proposal, schema, registry lookup, and `CanonicalRequest` are documented non-authoritative. `CanonicalRequest` contains no policy, approval, context, authorization, or execution reference. Full enforcement: Phases 5–6. |
| INV-002 Authorization originates in authenticated host context | Structurally supported | `SecurityContext`, `UserIntentEnvelope`, and `Authorization` remain non-publicly constructible. Phase 3 accepts none of them. Host attestation: Phase 4; issuance: Phase 6. |
| INV-003 Missing policy is denial | Deferred to Phase 5 | No policy loader or evaluator exists. |
| INV-004 Policy evaluation is deterministic | Deferred to Phase 5 | Registry, validation, and canonicalization transformations are deterministic but are not policy evaluation. |
| INV-005 Unknown content fails closed | Covered for Phase 3 boundary | Unknown/duplicate nested and root fields, unknown enums, null, missing required fields, exact type mismatch, unsupported schema/canonicalization versions, invalid identifiers, and ambiguous numeric strings have negative tests. Unsupported value types are absent from the closed API. |
| INV-006 Approval binds to canonical arguments | Canonical binding established; approval deferred | `CanonicalRequest` binds snapshot/tool/definition/schema/canonicalization versions plus every present field name, type, and value. Order permutations and mutation inequalities are tested. No approval response or confirmation exists until Phase 7. |
| INV-007 Authorization binds to the exact request | Canonical request boundary established; issuance deferred | Canonical bytes change across tool version, definition binding, schema identity, field presence, type, value, and array order. `Authorization` remains non-constructible; issuance/verification are Phase 6. |
| INV-008 Provenance defaults to untrusted | Structurally supported | `TrustClass` remains only `unknown`/`untrusted`; schema validation accepts no trust upgrade. Provenance verification remains Phase 4. |
| INV-009 Authorization expires | Deferred to Phase 6 | Phase 3 reads no clock and defines no authorization time. |
| INV-010 Approval and authorization are single use | Deferred to Phases 6–7 | No consumption, persistence, approval response, or authorization behavior exists. |
| INV-011 Execution requires a valid authorization artifact | Structurally supported | No executor target/API exists; registry lookup and canonical request are explicitly not execution authority. Verification remains Phases 6 and 9. |
| INV-012 Execution remains outside SecureToolKit | Covered through Phase 3 | All structural scripts reject executable targets, stored executable functions, callbacks, networking, and persistence. Phase 3 types contain no implementation/endpoint/runtime reference. |
| INV-013 Capabilities cannot escalate | Registry boundary covered; full enforcement deferred | Closed maximum-only capabilities remain unchanged. Phase 3 canonical requests contain no requested/granted capability API. Intersection remains Phase 5. |
| INV-014 Tool identity is unambiguous and version-bound | Registry and canonical binding covered | Phase 2 exact lookup/collision/lifecycle/staleness tests remain. Phase 3 requires non-publicly constructible `ToolLookupResult`, checks exact definition/schema reference, and encodes snapshot/tool/version/definition identity. |
| INV-015 Audit events are tamper-evident | Deferred to Phase 8 | Canonical bytes are deterministic but are not an audit chain or integrity mechanism. |
| INV-016 Audit minimizes sensitive content | Structurally supported | Audit shell remains non-constructible. Registry and schema errors expose stable reasons, safe paths/fields, and public limits without rejected raw values. Audit behavior remains Phase 8. |
| INV-017 Required security facilities never silently downgrade | Covered for Phase 2–3 facilities; later facilities deferred | Invalid schema/value/version/binding/limit/canonical-size states return typed failure with no partial request or fallback. Security-facility failures remain for their implementing phases. |

## Threat coverage added in Phase 3

| Threat or abuse case | Phase 3 mitigation and evidence | Residual boundary |
|---|---|---|
| T-003 Tool confusion | Canonical bytes bind exact snapshot, tool/version, definition ID, and schema ID/version | Host schema/registry administration and human display semantics remain operational responsibilities. |
| T-005 Argument smuggling | Duplicate occurrence preservation/rejection; closed objects; no defaults/coercion/null; exact type tags and lengths; strict string/integer policy | A permissive host parser can erase ambiguity before SecureToolKit; host parsing conformance remains required. |
| T-006 TOCTOU | Exact immutable definition/schema and snapshot bindings enter canonical bytes | External resource state and later authorization expiry/preconditions remain outside Phase 3. |
| T-011 Tool substitution | Tool, version, definition, schema, and snapshot bindings are canonical security data | Deployed executable attestation remains a host/later-phase concern. |
| T-013 Schema abuse | Finite inline closed schemas; depth/node/field/enum/array/string/canonical-size limits; unsupported versions and types fail closed | Work within limits still consumes resources; deployment quotas/isolation remain host responsibilities. |
| Numeric ambiguity | Typed `Int64`/`UInt64` only; no numeric text parsing or coercion; signed/unsigned tags differ | Host must reject or preserve ambiguous source lexemes rather than converting them permissively. |
| Unicode ambiguity | Canonicalization v1 accepts printable ASCII strings only, preserves spaces, and rejects all Unicode/non-printable alternatives without normalization | Internationalized values require a future reviewed version or host-owned ASCII-safe identifier contract. |
| Collection-order ambiguity | Schema-sorted object fields and deterministic permutations; array order remains significant | Cross-platform Swift execution remains pending until a supported toolchain/CI run. |

## Structural guarantees

- `Scripts/check_phase1_structure.py` preserves Phase 1 authority and package boundaries.
- `Scripts/check_phase2_structure.py` preserves deterministic registry and non-execution boundaries.
- `Scripts/check_phase3_structure.py` checks closed public `Sendable` schema values, opaque `CanonicalRequest` construction/storage, schema binding, occurrence-array objects, 70–90 test methods, required ADRs, and absence of `Codable`, JSON, type erasure, Foundation, networking, persistence, parser, hashing, cryptography, policy, authorization behavior, callbacks, and execution.
- XCTest source includes deterministic behavior, fixed bytes, permutations, type/value inequality, nested failure, and exact boundary cases. It is not reported as executed until a supported Swift 6 toolchain runs it.
