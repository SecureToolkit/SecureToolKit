# SecureToolKit Documentation

This index separates public orientation, normative security contracts,
implementation programs, operational evidence, and historical records. A
document's title or location does not grant authority.

## How to resolve conflicts

Use this precedence order and fail closed:

1. Frozen protocol specifications and accepted ADRs, including explicit
   supersession and accepted amendments.
2. Accepted phase architecture and implementation contracts.
3. Current phase decisions and security-remediation contracts.
4. Root security and API documents.
5. Conformance specifications and accepted governance records.
6. Migration guides and examples.
7. Operational evidence, release notes, reviews, and historical plans.

A contradiction between normative records is a release defect. It is not
permission to select the more permissive interpretation.

## Start here

- [Project overview](../README.md)
- [Host responsibility overview](../README.md#what-is-the-host)
- [FAQ](../FAQ.md)
- [Public roadmap](../ROADMAP.md)
- [Contributing](../CONTRIBUTING.md)
- [Security policy](../SECURITY.md)
- [Support](../SUPPORT.md)

## Core security and architecture

- [Vision](../VISION.md)
- [Architecture](../ARCHITECTURE.md)
- [Security model](../SECURITY_MODEL.md)
- [Threat model](../THREAT_MODEL.md)
- [Security invariants](../SECURITY_INVARIANTS.md)
- [Public API design](../API_DESIGN.md)
- [Public API inventory](PUBLIC_API_INVENTORY.md)
- [ADR index](adr/README.md)

## Frozen Phase 1–6 protocol

- [SecureToolKit Authorization Protocol](SECURETOOLKIT_PROTOCOL.md)
- [Phase 1 decisions](PHASE_1_DECISIONS.md)
- [Phase 2 decisions](PHASE_2_DECISIONS.md)
- [Phase 3 decisions](PHASE_3_DECISIONS.md)
- [Phase 4 decisions](PHASE_4_DECISIONS.md)
- [Phase 5 decisions](PHASE_5_DECISIONS.md)
- [Phase 6 decisions](PHASE_6_DECISIONS.md)
- [Invariant test matrix through Phase 6](INVARIANT_TEST_MATRIX.md)

## Phase 7 human confirmation

- [Accepted architecture](PHASE_7_ARCHITECTURE.md)
- [Architecture decisions](PHASE_7_DECISIONS.md)
- [ADR-0042: Human Confirmation Semantics](adr/ADR-0042-human-confirmation-semantics.md)
- [Implementation contract](PHASE_7_IMPLEMENTATION_CONTRACT.md)
- [Test matrix](PHASE_7_TEST_MATRIX.md)
- [Conformance requirements](PHASE_7_CONFORMANCE_REQUIREMENTS.md)
- [Implementation roadmap](PHASE_7_IMPLEMENTATION_ROADMAP.md)
- [Implementation slices](PHASE_7_IMPLEMENTATION_SLICES.md)
- [Acceptance gates](PHASE_7_ACCEPTANCE_GATES.md)
- [S01 structural-checker erratum](errata/PHASE_7_S01_STRUCTURAL_CHECKER_ERRATUM.md)

Planning documents retain the status metadata of the revision in which they
were accepted. Their “implementation not started” wording is historical
metadata, not a statement about the current source tree.

## Conformance and interoperability

- [Conformance Suite specification](CONFORMANCE_SUITE.md)
- [Interoperability specification](INTEROPERABILITY_SPEC.md)
- [Conformance report format](CONFORMANCE_REPORT_FORMAT.md)

Candidate corpus material is not an approved conformance result. Publication
status must be determined from the exact corpus identity, its authority record,
and its immutable review evidence.

## Integration and migration

- [Examples](../Examples/README.md)
- [Pre-1.0 migration index](MIGRATIONS.md)
- [RC0.1 migration](RC0_1_MIGRATION.md)
- [RC0.2 migration](RC0_2_MIGRATION.md)
- [RC0.1 security remediation](RC0_1_SECURITY_REMEDIATION.md)
- [RC0.2 security remediation](RC0_2_SECURITY_REMEDIATION.md)

Examples are explanatory and non-authoritative. They do not perform
Consumption or Execution.

## Release and review history

- [RC0_FINAL_1 release evidence](release/RC0_FINAL_1_RELEASE_EVIDENCE.md)
- [RC0 security review archive](security/reviews/README.md)
- [Historical Phase 1–6 roadmap](ROADMAP.md)

Operational evidence records results for exact historical commits and
toolchains. Test counts and platform claims do not automatically apply to the
current checkout.

## Repository documentation rules

- Keep one H1 heading per document.
- State whether a release, corpus, review, or result is approved, candidate,
  historical, or informational.
- Never use a candidate result as approved evidence.
- Preserve frozen hashes and explicit supersession records.
- Prefer links from this index over duplicating normative text.
- Keep secrets, customer data, raw prompts, and sensitive arguments out of
  documentation and evidence.
