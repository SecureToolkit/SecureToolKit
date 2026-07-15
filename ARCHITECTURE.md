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
| Policy language complexity or nondeterminism | Inconsistent critical decisions | Constrain policy representation and conformance tests before Phase 5 |
| Metadata accidentally treated as authority | Tool-controlled labels influence allow decisions | Phase 2 separates closed security classifications from non-authoritative display/description; Phase 5 must accept only reviewed security fields |
| Intent capture too vague | Confused-deputy authorization despite formal binding | Define intent granularity and renewal rules before Phase 4 |
| Audit tamper evidence without durable anchoring | Local attacker may truncate or replace entire history | Define sink and anchoring responsibilities before Phase 8 |
| Tool definition upgrades during in-flight work | Substitution or stale authorization | Phase 2 binds immutable snapshot/definition/tool versions and one-way retirement; later decisions must retain the exact reference |
| Host/executor contract drift | Execution may omit verification or consume incorrectly | Publish executor conformance suite before Phase 6/9 |

## Open questions

These are intentionally undecided; implementations must not invent answers silently.

1. Which digest and cryptographic algorithm-agility rules will later commit to Phase 3 canonical bytes?
2. Is `Authorization` an opaque in-memory capability, a signed portable artifact, or both?
3. What atomic consumption interface supports single-process and distributed hosts?
4. Which trusted time semantics and maximum lifetimes apply by trust class/capability?
5. What policy representation provides determinism, bounded evaluation, reviewability, and migration?
6. How granular must `UserIntentEnvelope` be, and when must intent be renewed?
7. Which provenance attestations can raise trust, and who is authorized to issue them?
8. How are registry and policy administration authenticated, versioned, rolled back, and revoked?
9. What privacy-preserving audit commitments and external anchoring are required for financial deployments?
10. Which private security disclosure contact and response process will govern the project before release?

Phase 3 resolved the schema subset, string/integer rules, deterministic ordering, canonical byte format, and limits in [docs/PHASE_3_DECISIONS.md](docs/PHASE_3_DECISIONS.md) and ADR-0016 through ADR-0019. It deliberately did not select hashing, cryptography, or an authorization artifact format.
