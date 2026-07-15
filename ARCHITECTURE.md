# Architecture

## Architectural rule

SecureToolKit is an authorization library, not an execution environment. Its output can be a denial, a confirmation requirement, or an authorization artifact. It never calls a side-effecting tool.

## Component model

| Component | Responsibility | Security boundary |
|---|---|---|
| Tool Registry | Resolve stable tool identity and version to exactly one immutable definition; reject absence, ambiguity, and collision | Core |
| Tool Definitions | Declare name, version, schema references, capabilities, and authorization-relevant constraints | Core data supplied through authorized host configuration |
| Tool Metadata | Human-facing title, risk explanation, data classifications, and safe display hints; never grants authority | Core data; untrusted for authorization unless policy explicitly uses a validated field |
| Tool Capabilities | Express the maximum privilege classes a definition may request; grants are the intersection of definition, host authority, intent, and policy | Core |
| User Intent | Bind a host-captured request to an authenticated subject, scope, freshness, and context; never inferred authoritatively from model text | Host-originated, evaluated by core |
| Provenance | Describe source, custody, verification, and trust classification of inputs | Core representation; host supplies attestable facts |
| Influence | Record content or systems that shaped a proposal, including indirect prompt sources | Core representation; absent influence data is not treated as clean |
| Policy Engine | Evaluate complete, versioned inputs deterministically and fail closed | Core |
| Authorization | Represent scoped, expiring, single-use permission bound to exact canonical request and policy decision | Core issues; host verifies and consumes |
| Confirmation | Produce a bound challenge and validate an authenticated host response; presentation and identity proof remain outside core | Split core/host adapter |
| Audit | Emit privacy-minimized events for security transitions with tamper-evident sequencing contracts | Core events; host persists/anchors |
| Execution | Verify/consume authorization and perform the tool side effect | **Outside SecureToolKit** |
| Idempotency | Bind one logical operation to one consumption key and define atomic replay/duplicate rejection | Core contract; host-backed atomic facility |
| Host Adapters | Supply authenticated context, trusted time, confirmation, policy/registry configuration, secure facilities, and audit sinks through narrow protocols | Outside core; trusted according to adapter role |

## Logical layers

```text
Untrusted proposal input
        |
        v
Host parsing -> typed proposal -> registry resolution -> schema validation -> canonical request
        |                                                   |
        +-------------------- fail closed -------------------+
                                                            v
Authenticated intent + provenance/influence + security context + policy version
                                                            |
                                                            v
                                             Deterministic policy decision
                                              /          |          \
                                           deny     confirmation    allow
                                                        |             |
                                              host adapter response   |
                                                        \             /
                                                   authorization
                                                        |
                                      trust boundary ends here
                                                        |
                                     host verifies + atomically consumes
                                                        |
                                                   host executes
```

## Required evaluation sequence

1. The host parses external input without coercion and preserves duplicate object field occurrences.
2. Resolve one exact tool definition and version from an immutable registry snapshot.
3. Validate arguments against the exact schema and constraints.
4. Produce a versioned canonical request binding tool identity and all arguments.
5. Require an authenticated `UserIntentEnvelope`, explicit `Provenance`/`Influence`, and complete `SecurityContext` appropriate to policy.
6. Evaluate one explicit policy version against immutable inputs.
7. Emit a `PolicyDecision` and corresponding audit event.
8. If required, create an `ApprovalChallenge` bound to the decision and canonical request; accept only a matching, fresh, authenticated host response.
9. Issue an `Authorization` with the narrowest capabilities, expiry, and single-use identity.
10. Return it to the host. The host independently verifies it, atomically consumes it, and only then executes.

Every step may deny. No later step can repair ambiguity or upgrade untrusted input into authenticated fact.

## State and concurrency

Public domain records should be immutable `struct` or closed `enum` values conforming to `Sendable`. Actors are appropriate for mutable, shared coordinators such as a future registry publisher, authorization issuer, or audit sequencer. Pure validation, canonicalization, and policy evaluation should remain deterministic value transformations and should not require actors.

No API may depend on hidden global state. Dependencies such as clocks, policy snapshots, registry snapshots, nonce sources, and consumption stores must be explicit, narrowly typed, and supplied by the host. This is constructor/protocol composition, not a dependency-injection framework.

## Snapshots and versioning

Registry definitions, schemas, canonicalization rules, and policies are evaluated as immutable, identified snapshots. A decision records every relevant version. Hot reload may publish a new snapshot for later evaluations but must not mutate an in-flight evaluation. Unknown or unavailable versions deny.

### Phase 2 Tool Registry contract

- `ToolRegistryDraft` is a mutable value-semantic staging area, not a published registry and not administrative authority.
- Initial and successor publication are pure, all-or-nothing transformations over explicit inputs.
- `ToolRegistrySnapshot` is immutable and `Sendable`; old snapshots remain unchanged and safe for concurrent reads.
- Snapshot identity is an explicit host-supplied ID plus a sequential positive generation. Publication reads no clock, randomness, locale, environment, network, or filesystem.
- Definitions are ordered by exact ASCII `ToolID`, numeric `ToolVersion`, then `ToolDefinitionID` regardless of insertion order.
- Exact lookup requires both `ToolID` and `ToolVersion`; no latest, alias, normalization, or fallback API exists.
- Snapshot-bound references reject stale snapshot or mismatched definition use.
- Lifecycle transitions publish successors: active may remain active or become deprecated/retired; deprecated may remain deprecated or become retired; retired remains retired.
- Successors retain prior definitions and cannot change same-version identity, schema reference, capabilities, or metadata. A changed contract requires a new `ToolVersion` and `ToolDefinitionID`.
- Ordinary lookup returns active or deprecated definitions and rejects retired definitions. Historical inspection is a separate non-authoritative API.
- The library does not authenticate registry administrators. A host must expose publication only through an authenticated configuration path; missing or indeterminate administrative authority means the host must not call publication.

Registry metadata and maximum capabilities classify a tool but do not grant host authority, express user intent, evaluate policy, issue authorization, or provide execution behavior.

### Phase 3 schema and canonical request contract

- `ToolDefinition` binds one exact `SchemaReference`; changing it changes immutable registration content.
- `SchemaDefinition` is a finite inline closed tree rooted at an object. It has no references, cycles, unions, maps, defaults, nullable fields, or additional properties.
- `StructuredValue` accepts host-parsed string, Boolean, `Int64`, `UInt64`, closed enum candidate, array, object, and an explicit rejected null marker. It performs no JSON/text parsing or coercion.
- Objects preserve field occurrences in arrays so duplicates reject. Schema fields are sorted by exact restricted ASCII name; input order never affects canonical output.
- Arrays preserve order and duplicate elements. Object order is insignificant.
- `SchemaValidator` is a pure value transformation with typed privacy-safe failures and deterministic resource limits.
- `CanonicalRequest` is opaque and constructible only after complete validation. It binds registry snapshot, tool/version, definition, schema/version, canonicalization version, field names, types, and values.
- Canonicalization version 1 uses tagged, length-delimited bytes, UTF-8 strings, and network-byte-order integers. It performs no hashing or cryptography.
- Schema and canonicalization versions are separate and closed. Unknown versions reject without fallback.

The host parser must not erase duplicate fields or coerce ambiguous numeral text. Canonical request bytes define the validated security meaning for later phases; they are not authorization or an execution token.

### Phase 4 authenticated binding contract

- Raw authority, attestation, context, intent, provenance, and influence claims
  are public data and untrusted by construction. Validated/trusted-boundary
  values have no public initializer and arise only through deterministic
  validators that the host must expose through authenticated integration paths.
- A host attestation binds one issuer, least-authority role, exact structural
  fact, subject, tenant, session state, and explicit validity interval. Context,
  intent, provenance, and complete-collection facts bind all security-relevant
  values, preventing substitution beneath a reused ID. Role/value/scope/freshness
  mismatch rejects. Attestations are structured evidence, not signatures.
- `SecurityContext` binds host-classified assurance, authentication methods, and
  optional separately attested delegation. It stores no credentials or secrets.
- `UserIntentEnvelope` binds exact identity, session state, freshness, renewal,
  intended capabilities/resources, and either one exact `CanonicalRequest` or
  one exact snapshot-bound tool definition. No wildcard or semantic intent path
  exists.
- Provenance and influence remain separate. Missing provenance is unknown;
  source labels and trusted transport never upgrade content. Unsupported
  transformations prevent host-verified lineage.
- Influence completeness is unknown, partial, or collector-attested complete
  per exact collection boundary. Multiple boundaries remain separate; empty
  unknown and empty complete do not collapse.
- `EvaluationInput` binds the exact canonical request, lookup, intent, context,
  requested scope, provenance, influence boundaries, applicable attestations,
  explicit time, and renewal generation. Any mismatch returns no partial value.

Phase 4 performs no policy evaluation, capability grant, resource entitlement,
authorization, confirmation, trusted-time lookup, cryptography, or execution.

## Phase 5 policy boundary

`PolicyDraft` stages host-administered typed definitions and publishes an
all-or-nothing immutable `PolicySnapshot`; the core does not authenticate,
persist, distribute, or select a global snapshot. `PolicyEvaluator` is stateless
and reads only one explicit snapshot plus one validated `EvaluationInput`.

Every rule is evaluated. Strict indeterminate propagation denies globally;
otherwise deny dominates confirmation and confirmation dominates allow. Exact
capability/resource ceilings intersect the already bounded Phase 4 request.
Display/descriptive metadata and canonical byte contents are not policy-visible.
`PolicyDecision` is immutable evidence, never authority. Execution remains outside
the trust boundary and authorization remains Phase 6.

## Host adapter principles

- Each adapter exposes the least authority needed for one role.
- Adapter results distinguish success from unavailable, invalid, and unverifiable states; none silently downgrade.
- Authentication and confirmation adapters return host-attested facts, not model assertions.
- Core APIs remain platform-neutral; Apple-specific APIs are separate future modules.
- An adapter that can execute tools is not passed into the authorization core.

## Architectural risks

| Risk | Consequence | Required response before relevant phase |
|---|---|---|
| Host parser loses duplicates or coerces values before validation | SecureToolKit cannot recover ambiguity erased before its typed boundary | Require host parsing conformance and preserve field occurrences/exact integer types before Phase 9 |
| Canonicalization implementation drift | Approval or artifact may bind to a different request than execution | Phase 3 freezes version 1 tags/lengths/order and a fixed vector; add cross-platform conformance execution before declaring the phase complete |
| Schema ID/version reused for different content | The same reference could validate under a substituted contract | Host configuration must enforce immutable schema content; decide schema publication/attestation before production policy deployment |
| Atomic single-use enforcement across processes | Replay or duplicate side effects | Define storage/transaction contract and failure semantics before Phase 6 |
| Trusted time rollback or skew | Expired authorization may appear valid | Specify clock trust and monotonic/wall-clock use before Phase 6 |
| Policy vocabulary expansion introduces ambiguity or nondeterminism | Inconsistent critical decisions | Preserve the Phase 5 closed bounded model; require an ADR, versioning decision, and permutation/limit tests for every extension |
| Metadata accidentally treated as authority | Tool-controlled labels influence allow decisions | Phase 2 separates closed security classifications from non-authoritative display/description; Phase 5 must accept only reviewed security fields |
| Host exposes authority/attestation validators to model-controlled code | Model claims could be accepted as host evidence despite controlled value construction | Integration must restrict these authority-sensitive entry points; cryptographic caller/evidence authentication remains Phase 6 |
| Bounded-tool intent lacks argument-to-resource semantics | Requested resource classifications could disagree with semantic fields inside canonical arguments | Phase 5 must define reviewed schema/policy mapping and deny when resource derivation is missing or indeterminate |
| Session-independent intent is used too broadly | Long-lived intent may outlive the user interaction that justified it | Hosts must use short explicit validity; Phase 5/6 must impose risk-specific requirements and lifetimes |
| Provenance/influence collector omits an unseen boundary | Apparently complete local evidence may miss an indirect injection path | Completeness remains boundary-local; future high-risk policy must treat absent/unknown boundaries conservatively |
| Audit tamper evidence without durable anchoring | Local attacker may truncate or replace entire history | Define sink and anchoring responsibilities before Phase 8 |
| Tool definition upgrades during in-flight work | Substitution or stale authorization | Phase 2 binds immutable snapshot/definition/tool versions and one-way retirement; later decisions must retain the exact reference |
| Host/executor contract drift | Execution may omit verification or consume incorrectly | Publish executor conformance suite before Phase 6/9 |

## Open questions

These are intentionally undecided; implementations must not invent answers silently.

1. Which digest and cryptographic algorithm-agility rules will later commit to Phase 3 canonical bytes?
2. Is `Authorization` an opaque in-memory capability, a signed portable artifact, or both?
3. What atomic consumption interface supports single-process and distributed hosts?
4. Which trusted time semantics and maximum lifetimes apply by trust class/capability?
5. How will policy snapshot origin, administrative authenticity, revocation, and rollback be protected operationally before production use?
6. What closed schema/policy mapping derives requested resource classifications
   from canonical argument fields?
7. Which assurance, provenance, completeness, and intent combinations must each
   Phase 5 policy class deny or escalate?
8. How are registry, host-authority, and policy administration authenticated,
   versioned, rolled back, and revoked?
9. What privacy-preserving audit commitments and external anchoring are required for financial deployments?
10. Which private security disclosure contact and response process will govern the project before release?

Phase 3 resolved the schema subset, string/integer rules, deterministic ordering, canonical byte format, and limits in [docs/PHASE_3_DECISIONS.md](docs/PHASE_3_DECISIONS.md) and ADR-0016 through ADR-0019. It deliberately did not select hashing, cryptography, or an authorization artifact format.

Phase 4 resolved structured intent granularity, non-cryptographic host
attestations, security-context construction, conservative provenance upgrades,
boundary-local influence completeness, explicit freshness, and complete input
binding in [docs/PHASE_4_DECISIONS.md](docs/PHASE_4_DECISIONS.md) and ADR-0020
through ADR-0024. At that boundary, policy meaning and authorization were deferred.

Phase 5 resolved the bounded typed policy representation, exact snapshot
publication, full-rule precedence, scope intersection, stable reasons, and inert
obligations in [docs/PHASE_5_DECISIONS.md](docs/PHASE_5_DECISIONS.md) and ADR-0025
through ADR-0029. Authorization, trusted time, cryptographic authenticity,
revocation, confirmation behavior, and execution remain deferred.
