# SecureToolKit

SecureToolKit is a Swift 6 security library that places a deterministic
authorization and policy boundary between LLM-generated tool proposals and
side-effecting host tools.

The model proposes. SecureToolKit decides whether authority may be issued. The host application executes.

> Project status: **RC0 final candidate over completed Phases 1–6.** The package implements controlled
> immutable structural authorization artifacts, exact issuance and validation,
> intersection-only scope including authenticated host authority, exact schema
> and definition continuity, typed argument/resource binding, explicit lifetime,
> and a declarative single-use host consumption contract. The current RC0.2
> baseline passed 397 XCTest methods under Swift 6.0.3 on Ubuntu.
> Current-baseline macOS validation remains pending. The package contains no confirmation behavior, execution, persistence,
> replay store, networking, hashing, cryptography, trusted clock, or platform adapter.

## Problem statement

Tool-using language models can produce useful structured requests, but model output is untrusted input. A fluent proposal is not evidence of user intent, identity, authority, provenance, or policy compliance. Connecting proposals directly to side effects creates confused-deputy, prompt-injection, replay, substitution, and argument-smuggling risks.

SecureToolKit defines a narrow layer that validates a registered tool proposal,
binds it to authenticated host context and user intent, and evaluates
deterministic policy. Phase 1–6 can issue structural authorization evidence only
for an eligible allow decision. Confirmation is a future phase. SecureToolKit
does not execute tools.

## Architecture

```mermaid
flowchart LR
    U["User / authenticated host context"] --> I["User intent"]
    K["Retained HostCapabilityBoundary"] --> B
    K --> A
    K --> H
    M["Model output (untrusted)"] --> P["Tool proposal"]
    R["Tool registry"] --> V["Validation and canonicalization"]
    P --> V
    I --> B["Phase 4 exact binding"]
    V --> B
    X["Attested context + provenance + influence"] --> B
    B --> EI["EvaluationInput"]
    EI --> E["Deterministic policy evaluator"]
    E -->|"deny"| D["Denial"]
    E -->|"confirmation required"| C["Future Phase 7 host flow"]
    E -->|"allow"| A["AuthorizationIssuer"]
    A --> Z["Authorization"]

    Z --> H["Host validates structural artifact"]
    H -->|"future atomic consumption"| T["Host-owned side-effecting execution"]

    subgraph STK["SecureToolKit trust boundary"]
      R
      V
      B
      EI
      E
      A
      Z
    end

    subgraph HOST["Host-controlled boundary"]
      U
      K
      I
      X
      C
      H
      T
    end
```

Execution, authentication, UI, secret storage, and platform facilities remain host responsibilities. Host adapters connect those facilities to narrow SecureToolKit protocols without moving execution into the library.

## Goals

- Make model proposals incapable of granting authority.
- Provide deterministic, fail-closed policy and authorization contracts.
- Bind approvals to canonical tool identity and canonical arguments.
- Represent intent, provenance, influence, capabilities, and trust explicitly.
- Issue scoped, expiring, single-use authorization artifacts.
- Support tamper-evident, privacy-minimized audit records.
- Offer a modern, concurrency-safe Swift 6 API with immutable `Sendable` values and actors only where mutable isolation is necessary.
- Keep the core platform-neutral and place Apple-specific facilities behind host adapters.

## Non-goals

- An agent framework, planner, model client, prompt framework, or tool executor.
- Semantic determination of whether a user “really meant” an action.
- JSON/text parsing, general serialization, networking, persistence, confirmation
  UI, cryptography, hashing, trusted-clock infrastructure, replay storage, Face
  ID, Secure Enclave, or platform adapters in Phase 6.
- Silent recovery from missing policy, provenance, secure storage, verification, or unknown schema content.

## Phase 2 usage

Only an authorized host configuration path should construct and publish registry definitions. Lookup resolves classification data; it never grants permission:

```swift
import SecureToolKitCore

let toolID = try ToolID(validating: "payments.submit")
let version = try ToolVersion(generation: 1)
let definitionID = try ToolDefinitionID(validating: "payments-submit-1")

let metadata = ToolMetadata(
    security: ToolSecurityMetadata(
        risk: .high,
        sideEffect: .financial,
        reversibility: .compensatable
    ),
    display: try ToolDisplayMetadata(
        title: "Submit Payment",
        safeSummary: "Submits one configured payment"
    ),
    descriptive: ToolDescriptiveMetadata(documentationReferenceID: nil)
)

let activeDefinition = try ToolDefinition(
    id: definitionID,
    toolID: toolID,
    version: version,
    lifecycle: .active,
    schemaDefinition: try SchemaDefinition(
        id: SchemaID(validating: "payments-submit"),
        version: .v1,
        root: ObjectSchema(fields: [
            FieldDefinition(
                name: FieldName(validating: "amount"),
                requirement: .required,
                kind: .signedInteger
            ),
            FieldDefinition(
                name: FieldName(validating: "memo"),
                requirement: .optional,
                kind: .string
            ),
        ])
    ),
    maximumCapabilities: [Capability(id: .financialTransfer)],
    metadata: metadata
)

var draft = ToolRegistryDraft()
try draft.add(activeDefinition)

let snapshot = try draft.publishInitial(
    snapshotID: ToolRegistrySnapshotID(validating: "primary-registry"),
    version: ToolRegistrySnapshotVersion(generation: 1)
)

let result = try snapshot.lookup(toolID: toolID, version: version)
// result.definition and result.reference are registry facts, not authority.

do {
    _ = try snapshot.lookup(
        toolID: try ToolID(validating: "calendar.create-draft"),
        version: try ToolVersion(generation: 1)
    )
} catch let error as ToolRegistryError where error.reason == .unknownTool {
    // Fail closed without exposing the rejected raw identifier in the error.
}
```

Lifecycle changes publish a new snapshot. A deprecated definition remains exactly resolvable with explicit lifecycle status; a retired definition produces `retiredDefinition` during ordinary lookup and is available only through historical inspection. There is no latest-version fallback.

See [Examples/README.md](Examples/README.md) for a complete active-to-retired example. Publication, definition, capability, metadata, and lookup values grant no authority.

The exact identifier, lifecycle, snapshot, metadata, capability, and resource-limit decisions are documented in [docs/PHASE_2_DECISIONS.md](docs/PHASE_2_DECISIONS.md).

## Phase 3 usage

The host parses external input and preserves object field occurrences. SecureToolKit validates the resulting typed values against the exact schema bound to the resolved definition:

```swift
let schema = result.definition.schemaDefinition

let arguments = StructuredObject(fields: [
    StructuredField(
        name: try FieldName(validating: "amount"),
        value: .signedInteger(5_000)
    ),
])

let canonical = try SchemaValidator.canonicalRequest(
    for: result,
    schema: schema,
    proposal: ToolProposal(
        id: ProposalID(rawValue: "proposal-1"),
        toolID: toolID,
        toolVersion: version,
        arguments: arguments,
        provenance: Provenance(source: .model, trustClass: .untrusted),
        influences: []
    ),
    proposalAssessment: validatedHostProposalAssessment,
    hostCapabilityBoundary: retainedHostCapabilityBoundary,
    canonicalizationVersion: .v1
)

let bytes = canonical.canonicalBytes()
// Deterministic security bytes only: not approval, authorization, or execution authority.
```

Objects are occurrence arrays so duplicate keys remain detectable. Unknown or duplicate fields, missing required fields, null, type mismatches, unknown enums, unsafe strings, unsupported versions, and limit violations reject without coercion or partial output. Object input order is irrelevant; array order is significant. See [docs/PHASE_3_DECISIONS.md](docs/PHASE_3_DECISIONS.md).

## Phase 4 usage

Phase 4 takes an existing exact `CanonicalRequest` and matching registry lookup,
then validates explicit host context, structured intent, privacy-safe provenance,
influences, and boundary-local completeness into one immutable
`EvaluationInput`. Raw claims are not trusted; validated values have no public
initializer and require exact-role, exact-scope, fresh host evidence.

The complete pseudo-code walkthrough is in
[Examples/PHASE_4.md](Examples/PHASE_4.md). It includes controlled authority and
attestation validation, `SecurityContext`, exact-request intent, model/retrieved
provenance, user-prompt/document influences, attested completeness, successful
input construction, and typed mismatch rejection. It evaluates no policy and
produces no authorization or side effect.

## Phase 5 deterministic policy

Phase 5 publishes bounded immutable policy snapshots and evaluates every rule
against one exact `EvaluationInput`. Conditions use a closed typed vocabulary;
missing or unknown policy, no eligible match, indeterminate evidence, or scope
excess denies. Conflict precedence is deny, then confirmation, then allow.
Capabilities and exact resources are intersected through every matched non-deny
rule and are never added or unioned.

`PolicyDecision` has no public initializer and binds the exact input and policy
snapshot. Its reasons, matched rules, constraints, and inert obligations are
deterministically ordered. **An allow decision is not Authorization and cannot
execute a tool.** See [Examples/PHASE_5.md](Examples/PHASE_5.md) and
[docs/PHASE_5_DECISIONS.md](docs/PHASE_5_DECISIONS.md).

## Phase 6 authorization

Phase 6 turns one exact eligible allow decision into immutable structural
authorization evidence through the only construction path,
`AuthorizationIssuer`. Issuance rechecks the exact input, canonical request, tool
definition, registry snapshot, policy snapshot, subject, tenant, session,
delegation, generation, obligations, scope, and lifetime. Capability scope is the
intersection of definition, authenticated host authority, intent, request, and
policy. Resource scope is derived from reviewed typed canonical arguments and
intersected with host authority, intent, request, and policy.

RC0.1 requires the host to retain one opaque `HostCapabilityBoundary` and pass it
independently to authority bootstrap, issuance, and validation. Equal descriptive
IDs from another boundary are not equivalent. See
[docs/RC0_1_SECURITY_REMEDIATION.md](docs/RC0_1_SECURITY_REMEDIATION.md) and
[docs/RC0_1_MIGRATION.md](docs/RC0_1_MIGRATION.md).

`AuthorizationValidator` receives complete host expectations, including an
independently expected `AuthorizationID`, and an explicit time. It returns a
reference, complete future `AuthorizationConsumptionBinding`, and
`atomicSingleUseRequired`; it does not consume,
persist, confirm, or execute. Replay storage, trusted time, and cryptographic
authenticity do not exist in Phase 6. See [Examples/PHASE_6.md](Examples/PHASE_6.md)
and [docs/PHASE_6_DECISIONS.md](docs/PHASE_6_DECISIONS.md).

## Threat model overview

SecureToolKit assumes model proposals, retrieved content, tool output, and absent provenance are untrusted. It addresses prompt injection, tool confusion and substitution, confused-deputy behavior, argument/schema abuse, replay, duplicate execution, time-of-check/time-of-use races, and capability or privilege escalation through explicit bindings and fail-closed decisions. It cannot make a compromised host, dishonest adapter, or incorrectly registered tool safe. See [THREAT_MODEL.md](THREAT_MODEL.md).

## Roadmap

| Phase | Outcome |
|---|---|
| 0 — Architecture | Documentation contract, threat model, invariants, API philosophy, ADRs |
| 1 — Package skeleton | Compilable public type shells and test harness, with no authorization behavior |
| 2 — Tool Registry | Deterministic registration, identity, metadata, capabilities, collision rejection |
| 3 — Schema Validation | Closed typed schemas, fail-closed validation, canonical request representation |
| 4 — Intent Binding | Authenticated intent envelopes and explicit influence/provenance binding |
| 5 — Policy Engine | Deterministic, fail-closed evaluation and explainable decisions |
| 6 — Authorization | Scoped, expiring structural artifacts with exact bindings and a single-use host contract |
| 7 — Confirmation | Adapter contracts and challenge/response binding; no library-owned UI |
| 8 — Audit | Privacy-minimized, tamper-evident event chain and export contracts |
| 9 — Demo | Host-owned reference integration with a non-production executor |
| 10 — Release | Security review, API stability, documentation, CI, and release process |

Detailed gates are in [docs/ROADMAP.md](docs/ROADMAP.md).

## Current status and documentation

Phases 0–6 and the RC0.1/RC0.2 security remediations are implemented. The
current milestone is an RC0 final Phase 1–6 source freeze; Phase 7 has not begun.
This baseline is not a complete production authorization system because trusted
time, cryptographic authenticity, durable atomic consumption, replay storage,
revocation, audit persistence, and executor binding do not exist.

The [documentation map](docs/README.md) identifies normative records, migration
guidance, examples, and the
[RC0 security review archive](docs/security/reviews/README.md).

## Supported platforms

The package declares macOS 13, iOS 16, tvOS 16, watchOS 9, and visionOS 1
deployment minima and uses Swift 6 language mode. Swift 6.0 on Ubuntu 22.04 is
the validated non-Apple baseline. macOS 15 with Swift 6 is configured in CI;
successful current-baseline macOS evidence remains pending. Windows and the
non-macOS Apple SDK targets are not claimed as executed validation platforms.

## Security policy

Read [SECURITY.md](SECURITY.md) before reporting a vulnerability. Do not put
secrets, customer data, raw prompts, or exploit details in a public issue. A
published private reporting route remains required before a public production
release.

## Contributing

Read [AGENTS.md](AGENTS.md), [SECURITY_INVARIANTS.md](SECURITY_INVARIANTS.md), and [CONTRIBUTING.md](CONTRIBUTING.md) before proposing changes. Work proceeds one approved phase at a time. Every invariant requires negative tests when implementation begins, and the complete suite must pass before a phase is declared complete.

## License

SecureToolKit is licensed under [Apache License 2.0](LICENSE). The rationale is recorded in [ADR-0011](docs/adr/ADR-0011-license.md).
