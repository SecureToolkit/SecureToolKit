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
Strict decoding -> registry resolution -> schema validation -> canonical request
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

1. Strictly decode the proposal; reject unknown fields and unknown enum values.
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

## Host adapter principles

- Each adapter exposes the least authority needed for one role.
- Adapter results distinguish success from unavailable, invalid, and unverifiable states; none silently downgrade.
- Authentication and confirmation adapters return host-attested facts, not model assertions.
- Core APIs remain platform-neutral; Apple-specific APIs are separate future modules.
- An adapter that can execute tools is not passed into the authorization core.

## Architectural risks

| Risk | Consequence | Required response before relevant phase |
|---|---|---|
| Canonicalization ambiguity | Approval or artifact may bind to a different request than execution | Select a formal encoding and numeric/text rules before Phase 3 |
| Atomic single-use enforcement across processes | Replay or duplicate side effects | Define storage/transaction contract and failure semantics before Phase 6 |
| Trusted time rollback or skew | Expired authorization may appear valid | Specify clock trust and monotonic/wall-clock use before Phase 6 |
| Policy language complexity or nondeterminism | Inconsistent critical decisions | Constrain policy representation and conformance tests before Phase 5 |
| Metadata accidentally treated as authority | Tool-controlled labels influence allow decisions | Classify policy-visible fields and validate them before Phase 2 |
| Intent capture too vague | Confused-deputy authorization despite formal binding | Define intent granularity and renewal rules before Phase 4 |
| Audit tamper evidence without durable anchoring | Local attacker may truncate or replace entire history | Define sink and anchoring responsibilities before Phase 8 |
| Tool definition upgrades during in-flight work | Substitution or stale authorization | Bind exact definition versions and define retirement behavior before Phase 2 |
| Host/executor contract drift | Execution may omit verification or consume incorrectly | Publish executor conformance suite before Phase 6/9 |

## Open questions

These are intentionally undecided; implementations must not invent answers silently.

1. Which canonical serialization and digest algorithms/algorithm-agility rules will be normative?
2. Is `Authorization` an opaque in-memory capability, a signed portable artifact, or both?
3. What atomic consumption interface supports single-process and distributed hosts?
4. Which trusted time semantics and maximum lifetimes apply by trust class/capability?
5. What policy representation provides determinism, bounded evaluation, reviewability, and migration?
6. How granular must `UserIntentEnvelope` be, and when must intent be renewed?
7. Which provenance attestations can raise trust, and who is authorized to issue them?
8. How are registry and policy administration authenticated, versioned, rolled back, and revoked?
9. What privacy-preserving audit commitments and external anchoring are required for financial deployments?
10. Which private security disclosure contact and response process will govern the project before release?

Phase 1 resolved the toolchain, platform, module, serialization, CI/formatting, and license choices in [docs/PHASE_1_DECISIONS.md](docs/PHASE_1_DECISIONS.md). It did not resolve any later-phase algorithm or artifact format.
