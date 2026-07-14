# SecureToolKit

SecureToolKit is a proposed Swift security library for placing a deterministic authorization and policy boundary between LLM-generated tool proposals and side-effecting host tools.

The model proposes. SecureToolKit decides whether authority may be issued. The host application executes.

> Project status: **Phase 1 — package skeleton.** The package contains documented value-type shells and structural tests, but intentionally contains no authorization runtime or execution behavior.

## Problem statement

Tool-using language models can produce useful structured requests, but model output is untrusted input. A fluent proposal is not evidence of user intent, identity, authority, provenance, or policy compliance. Connecting proposals directly to side effects creates confused-deputy, prompt-injection, replay, substitution, and argument-smuggling risks.

SecureToolKit defines a narrow layer that validates a registered tool proposal, binds it to authenticated host context and user intent, evaluates deterministic policy, obtains confirmation when policy requires it, and issues a scoped authorization artifact. It does not execute tools.

## Architecture

```mermaid
flowchart LR
    U["User / authenticated host context"] --> I["User intent"]
    M["Model output (untrusted)"] --> P["Tool proposal"]
    R["Tool registry"] --> V["Validation and canonicalization"]
    P --> V
    I --> E["Policy engine"]
    V --> E
    X["Provenance and security context"] --> E
    E -->|"deny"| D["Denial"]
    E -->|"confirmation required"| C["Host confirmation adapter"]
    C --> A["Authorization"]
    E -->|"allow without confirmation"| A
    E --> Q["Audit events"]
    C --> Q
    A --> Q

    A --> H["Host application"]
    H -->|"verifies and consumes artifact"| T["Side-effecting tool execution"]

    subgraph STK["SecureToolKit trust boundary"]
      R
      V
      E
      A
      Q
    end

    subgraph HOST["Host-controlled boundary"]
      U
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
- Networking, persistence, confirmation UI, cryptographic implementation, Face ID, Secure Enclave, or platform adapters in Phase 0.
- Silent recovery from missing policy, provenance, secure storage, verification, or unknown schema content.

## Phase 1 usage

Phase 1 can represent host-defined, untrusted proposal values without selecting a wire format or performing any action:

```swift
import SecureToolKitCore

struct InvoiceArguments: Sendable, Hashable {
    let invoiceReference: String
}

let proposal = ToolProposal(
    id: ProposalID(rawValue: "proposal-1042"),
    toolID: ToolID(rawValue: "payments.submit"),
    toolVersion: ToolVersion(rawValue: "1"),
    arguments: InvoiceArguments(invoiceReference: "invoice-1042"),
    provenance: Provenance(source: .model, trustClass: .untrusted),
    influences: []
)
```

Construction performs no validation and grants no authority. There is no assessment engine, authorization issuer, adapter, or executor in Phase 1.

## Threat model overview

SecureToolKit assumes model proposals, retrieved content, tool output, and absent provenance are untrusted. It addresses prompt injection, tool confusion and substitution, confused-deputy behavior, argument/schema abuse, replay, duplicate execution, time-of-check/time-of-use races, and capability or privilege escalation through explicit bindings and fail-closed decisions. It cannot make a compromised host, dishonest adapter, or incorrectly registered tool safe. See [THREAT_MODEL.md](THREAT_MODEL.md).

## Roadmap

| Phase | Outcome |
|---|---|
| 0 — Architecture | Documentation contract, threat model, invariants, API philosophy, ADRs |
| 1 — Package skeleton | Compilable public type shells and test harness, with no authorization behavior |
| 2 — Tool Registry | Deterministic registration, identity, metadata, capabilities, collision rejection |
| 3 — Schema Validation | Strict schemas, unknown-field rejection, canonical argument representation |
| 4 — Intent Binding | Authenticated intent envelopes and explicit influence/provenance binding |
| 5 — Policy Engine | Deterministic, fail-closed evaluation and explainable decisions |
| 6 — Authorization | Scoped, expiring, single-use artifacts bound to canonical requests |
| 7 — Confirmation | Adapter contracts and challenge/response binding; no library-owned UI |
| 8 — Audit | Privacy-minimized, tamper-evident event chain and export contracts |
| 9 — Demo | Host-owned reference integration with a non-production executor |
| 10 — Release | Security review, API stability, documentation, CI, and release process |

Detailed gates are in [docs/ROADMAP.md](docs/ROADMAP.md).

## Contributing

Read [AGENTS.md](AGENTS.md), [SECURITY_INVARIANTS.md](SECURITY_INVARIANTS.md), and [CONTRIBUTING.md](CONTRIBUTING.md) before proposing changes. Work proceeds one approved phase at a time. Every invariant requires negative tests when implementation begins, and the complete suite must pass before a phase is declared complete.

## License

SecureToolKit is licensed under [Apache License 2.0](LICENSE). The rationale is recorded in [ADR-0011](docs/adr/ADR-0011-license.md).
