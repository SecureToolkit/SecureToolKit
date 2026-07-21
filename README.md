# SecureToolKit

![Swift 6](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white)
![Swift Package Manager](https://img.shields.io/badge/SwiftPM-compatible-orange)
![License](https://img.shields.io/badge/license-Apache--2.0-blue)

SecureToolKit is a deterministic security layer between LLM-generated tool
proposals and side-effecting host tools.

**The model proposes. SecureToolKit evaluates authority. The host executes.**

SecureToolKit is not an agent framework, model client, tool runner, or approval
UI. It is a Swift 6 library for building explicit, fail-closed authorization
pipelines around untrusted model output.

> **Project status:** pre-1.0 Phase 7 RC1 candidate. Phases 1–6 have a frozen
> protocol baseline, and the repository contains the Phase 7 human-confirmation
> implementation. This is not production-readiness approval. Trusted time,
> cryptographic authenticity, durable replay prevention, atomic Consumption,
> revocation, audit persistence, and Execution remain Host responsibilities or
> later-phase work. The official conformance publication and final release
> closure must be evaluated separately from implementation completeness.

## Why SecureToolKit exists

Language models produce useful structured proposals, but a persuasive proposal
is not evidence of identity, user intent, authority, policy compliance, or
consent. Connecting model output directly to tools creates prompt-injection,
confused-deputy, substitution, argument-smuggling, replay, and privilege-
escalation risks.

Ordinary authorization systems typically begin with an authenticated principal
requesting a known operation. Tool-using LLM applications add another boundary:
the proposed operation and its arguments may be assembled from untrusted model
output, retrieved documents, tool output, or other influenced content.
SecureToolKit makes that boundary explicit and binds every security decision to
reviewed typed inputs.

## Core properties

- Model output never grants authority.
- Unknown, missing, malformed, stale, or unverifiable security input fails
  closed.
- Tool identity, schema, canonical arguments, intent, provenance, policy,
  capability scope, resources, and Host authority are bound exactly.
- Policy evaluation is deterministic and intersection-only.
- Human confirmation is explicit evidence bound to one exact prospective
  Authorization; authentication alone is not confirmation.
- Authorization and validation are evidence, not Execution.
- Validation is pure, repeatable, and non-consuming.
- Consumption and side-effecting Execution remain Host-owned boundaries.
- Core values favor immutable `Sendable` types and explicit dependencies.
- The package has no third-party dependencies.

## Architecture

```mermaid
flowchart LR
    M["Model output\nUntrusted proposal"] --> R["Registry and schema validation"]
    H["Authenticated Host context\nIntent and authority"] --> B["Exact input binding"]
    R --> B
    B --> P["Deterministic policy evaluation"]
    P -->|deny| D["Denial"]
    P -->|confirmation required| C["Bound human confirmation"]
    P -->|eligible allow| A["Authorization evidence"]
    C --> A
    A --> V["Pure validation"]
    V --> X["Host atomic Consumption"]
    X --> E["Host Execution"]

    subgraph STK["SecureToolKit"]
        R
        B
        P
        C
        A
        V
    end

    subgraph HOST["Host trust boundary"]
        H
        X
        E
    end
```

SecureToolKit never invokes the side-effecting tool. The Host must independently
protect authentication, trusted time, durable single-use Consumption, secrets,
storage, audit, and Execution.

## Features

| Area | What SecureToolKit provides |
|---|---|
| Tool registry | Exact tool/version lookup, immutable snapshots, lifecycle rules, bounded metadata and capabilities |
| Schema validation | Closed typed schemas, duplicate/unknown rejection, deterministic canonical request bytes |
| Intent and provenance | Authenticated intent, explicit provenance and influence completeness, exact Host boundary binding |
| Policy | Bounded immutable policies, deterministic precedence, fail-closed decisions, intersection-only scope |
| Authorization | Scoped and expiring structural evidence with exact identity, definition, policy, request, and Host bindings |
| Human confirmation | Explicit affirmative evidence bound to reviewed presentation facts and one prospective Authorization |
| Validation | Pure, deterministic, non-consuming reconstruction against independently retained expectations |
| Conformance | Language-neutral conformance, interoperability, and report specifications |

## Quick start

Requirements:

- Swift 6.0 or newer
- Swift Package Manager

From a checkout:

```console
swift package describe
swift build
swift test
swift format lint --recursive --strict Package.swift Sources Tests
```

Run the structural contract checks:

```console
python3 Scripts/check_phase1_structure.py
python3 Scripts/check_phase2_structure.py
python3 Scripts/check_phase3_structure.py
python3 Scripts/check_phase4_structure.py
python3 Scripts/check_phase5_structure.py
python3 Scripts/check_phase6_structure.py
```

The first public release should be consumed by an exact released tag. Until a
public repository URL and release tag exist, use a local package dependency for
evaluation:

```swift
dependencies: [
    .package(path: "../SecureToolKit")
]
```

Then add `SecureToolKitCore` to the consuming target.

## Example use case

A financial application receives a model proposal to submit a payment. The Host
resolves the exact registered tool and validates typed arguments. SecureToolKit
binds that canonical request to authenticated intent, provenance, Host
capability limits, and a fixed policy snapshot. A policy requiring human
confirmation produces a challenge whose presentation facts come only from
reviewed metadata and the prospective Authorization. An explicit affirmative
response can produce confirmation evidence for that exact operation.

After pure validation, the Host still must atomically consume the authorization
identity before it invokes its own payment executor. Reusing the confirmation,
changing an argument, substituting a tool definition, broadening scope, using a
parallel Host boundary, or omitting a required binding fails closed.

The [official Examples package](Examples/README.md) provides guided Host
integration paths for Basic Authorization, Policy Evaluation, Host Boundaries,
Human Confirmation, Validation, and adversarial Threat Model cases. Detailed
Phase 4–6 walkthroughs remain available from the Examples index.

Examples are explanatory and do not grant authority or perform Execution.

## Stable and experimental surfaces

| Status | Surface |
|---|---|
| Frozen | Phase 1–6 protocol semantics and canonicalization v1 |
| Accepted | Phase 7 architecture and implementation contract |
| RC candidate | Swift Phase 7 implementation and public API |
| Not released | No Phase 7 conformance corpus has an approved public release identity |
| Not implemented here | Trusted time, cryptographic authenticity, durable replay storage, atomic Consumption, audit persistence, revocation, networking, UI, and Execution |

Pre-1.0 APIs may change only through the repository's accepted decision and
migration process. “RC candidate” does not mean production-ready.

## Documentation

Start with the [documentation index](docs/README.md).

- [Vision](VISION.md)
- [Architecture](ARCHITECTURE.md)
- [Security model](SECURITY_MODEL.md)
- [Threat model](THREAT_MODEL.md)
- [Security invariants](SECURITY_INVARIANTS.md)
- [Public API philosophy](API_DESIGN.md)
- [Frozen Phase 1–6 protocol](docs/SECURETOOLKIT_PROTOCOL.md)
- [Phase 7 architecture](docs/PHASE_7_ARCHITECTURE.md)
- [Phase 7 implementation contract](docs/PHASE_7_IMPLEMENTATION_CONTRACT.md)
- [Architecture decisions](docs/adr/README.md)
- [FAQ](FAQ.md)

## Repository structure

```text
SecureToolKit/
├── Sources/SecureToolKitCore/   # Platform-neutral library
├── Tests/SecureToolKitTesting/  # Deterministic and negative tests
├── Scripts/                     # Structural contract checks
├── Examples/                    # Non-executing integration examples
├── docs/                        # Protocol, decisions, governance, and evidence
├── Package.swift
└── README.md
```

## Roadmap

See [ROADMAP.md](ROADMAP.md) for the public roadmap and status boundaries. Phase
8 has not begun, and this repository preparation does not start it.

## Security

Read [SECURITY.md](SECURITY.md) before reporting a vulnerability. Never post
credentials, customer data, raw prompts, or exploitable details in a public
issue.

## Contributing and support

- [Contributing guide](CONTRIBUTING.md)
- [Code of Conduct](CODE_OF_CONDUCT.md)
- [Support](SUPPORT.md)
- [Changelog](CHANGELOG.md)

## License

SecureToolKit is available under the [Apache License 2.0](LICENSE). The license
choice is recorded in [ADR-0011](docs/adr/ADR-0011-license.md).
