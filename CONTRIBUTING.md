# Contributing to SecureToolKit

Thank you for helping improve SecureToolKit. This project treats public API and
documentation changes as security-relevant work: a model proposal never grants
authority, validation never executes or consumes, and the Host owns every side
effect.

The repository is currently a pre-1.0 Phase 7 RC1 candidate. Phase 8 has not
begun. Contributions must not introduce later-phase behavior or alter frozen
protocol semantics without an explicitly accepted decision.

## Before contributing

Read these documents in order:

1. [Engineering rules](AGENTS.md)
2. [Vision](VISION.md)
3. [Security model](SECURITY_MODEL.md)
4. [Security invariants](SECURITY_INVARIANTS.md)
5. [Architecture](ARCHITECTURE.md)
6. [Public API design](API_DESIGN.md)
7. [Threat model](THREAT_MODEL.md)
8. [Documentation index](docs/README.md)
9. Relevant [architecture decisions](docs/adr/README.md)

Security vulnerabilities follow [SECURITY.md](SECURITY.md), not the ordinary
issue workflow.

## Development setup

Requirements:

- Swift 6.0 or newer
- Swift Package Manager
- Python 3 for structural checks

Validate a checkout with:

```console
swift package describe
swift build
swift test
swift test --verbose
swift format lint --recursive --strict Package.swift Sources Tests
python3 Scripts/check_phase1_structure.py
python3 Scripts/check_phase2_structure.py
python3 Scripts/check_phase3_structure.py
python3 Scripts/check_phase4_structure.py
python3 Scripts/check_phase5_structure.py
python3 Scripts/check_phase6_structure.py
git diff --check
```

Use `swift format --in-place --recursive Package.swift Sources Tests` before
submitting Swift changes.

## Change discipline

- Work on one explicitly approved scope at a time.
- State the security objective, scope, non-goals, and affected invariants.
- Treat model output, retrieved content, tool output, and missing provenance as
  untrusted.
- Treat every new public field, enum case, default, schema, initializer, and
  conversion as a security decision.
- Keep the core deterministic and dependency-free unless an accepted ADR says
  otherwise.
- Prefer immutable `Sendable` values and explicit dependencies.
- Never introduce a hidden clock, hidden global state, implicit authority,
  default policy, or permissive fallback.
- Do not weaken or remove a test solely to make a change pass.
- Add negative coverage for each applicable invariant and threat.
- Keep credentials, secrets, personal data, customer records, raw prompts, and
  sensitive arguments out of code, tests, examples, issues, and logs.

## Architecture decisions

A new or superseding ADR is required before changing a trust boundary,
authority source, canonical representation, policy meaning, controlled artifact,
provenance semantics, confirmation semantics, single-use contract, audit
integrity, public module boundary, or executor boundary.

Accepted ADRs and frozen protocol records take precedence over examples and
historical evidence. A contradiction is a release defect, not permission to use
the more permissive interpretation.

## Pull requests

Keep pull requests narrow and include:

- the problem and security impact;
- files and public APIs affected;
- invariants and threat-model entries reviewed;
- positive and negative tests added or changed;
- exact validation commands and results;
- migration or compatibility impact;
- confirmation that Execution remains outside SecureToolKit; and
- confirmation that unrelated worktree changes were not included.

Reviewers should be able to reproduce the result from one commit without
private context.

## Review checklist

- Can model-controlled content create, infer, or broaden authority?
- Do unknown, missing, stale, malformed, duplicate, or unverifiable values fail
  closed?
- Are tool identity, schema, arguments, subject, tenant, session, delegation,
  policy, Host boundary, capabilities, and resources bound exactly?
- Are capabilities and resources intersected rather than unioned?
- Can authentication substitute for human confirmation?
- Are validation, Consumption, and Execution still separate?
- Are errors deterministic and privacy-safe?
- Are time, replay, substitution, concurrency, and boundary negatives covered?
- Do all applicable tests, format checks, and structural checks pass?

## Community standards

Participation is governed by [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md). General
questions and non-security support follow [SUPPORT.md](SUPPORT.md).
