# Security Invariants

These invariants are normative for the phase in which they apply. They do not
claim that a deferred facility already exists. Later phases must implement their
applicable invariants and add negative tests proving that violating inputs are
rejected.

## Applicability at the RC0 final Phase 1–6 baseline

| Category | Invariants | Meaning now |
|---|---|---|
| Implemented core guarantees | INV-001–005, INV-007–008, INV-012–014, INV-016, INV-018–031 | Enforced structurally by the Phase 1–6 core, subject to the explicit host trust assumptions in the security model |
| Host integration obligations | INV-002, INV-009–011, INV-017 | The core provides structural inputs/results, explicit time, expiry, and a consumption contract; the host must authenticate, supply trustworthy time, verify, atomically consume, and refuse execution on failure |
| Future-phase requirements | INV-006 approval behavior, INV-010 approval single use, INV-015 audit tamper evidence, and future-facility portions of INV-017 | Normative requirements for later approved phases; not implemented or claimed by Phase 1–6 |
| Production prerequisites | Trusted time for INV-009; durable atomic consumption/replay handling for INV-010; host verification/executor binding for INV-011; durable tamper-evident audit for INV-015; cryptographic authenticity, revocation, and fail-closed facility integration under INV-017 | Required before a host may claim a complete production authorization deployment; absent from RC0 final |

An invariant can span categories. In particular, authorization expiry is checked
against explicit host-supplied time, but Phase 1–6 does not provide trusted time;
authorization carries a single-use contract, but validation does not consume;
and execution remains entirely outside SecureToolKit.

## Authority

### INV-001 — Models never authorize

Model output, semantic classifiers, retrieved content, and tool output can propose, deny, or cause escalation. They cannot create authenticated facts, confirmation, policy, capabilities, or authorization.

**Required negative tests:** forged model approval; model-supplied identity; model-supplied capability; semantic “safe” result attempting to cause allow.

### INV-002 — Authorization originates in authenticated host context

Issuance requires a valid, fresh `SecurityContext` and installed policy. The granted subject and authority cannot exceed host-attested authority.

**Required negative tests:** absent/stale context; subject mismatch; unauthenticated context; delegated-scope excess.

### INV-003 — Missing policy is denial

No default, cached guess, or permissive fallback is used when a required policy or exact policy version is missing, invalid, or unavailable.

**Required negative tests:** no policy; wrong version; failed load; unsupported policy construct.

### INV-004 — Policy evaluation is deterministic

The same versioned, canonical input and policy produce the same outcome and reason codes. Critical evaluation does not depend on model output, network state, locale, unordered iteration, hidden globals, or unbound wall-clock reads.

**Required negative tests:** locale changes; collection order changes; repeated evaluation; implicit time/network/randomness access.

## Validation and binding

### INV-005 — Unknown content fails closed

Unknown fields, enum values, schema versions, tool versions, capability types, policy constructs, and canonicalization versions are rejected.

**Required negative tests:** extra nested/top-level fields; unknown enums; unsupported versions; duplicate/ambiguous keys.

### INV-006 — Approval binds to canonical arguments

An approval response is valid only for the exact registered tool identity, definition/schema/canonicalization versions, complete canonical arguments, subject, intent, decision, capabilities, policy, and challenge.

**Required negative tests:** change each binding independently; alternate encodings; display/canonical mismatch; omitted default-valued argument.

### INV-007 — Authorization binds to the exact request

An authorization cannot be used for another tool, tool version, schema, canonicalization version, argument set, subject, tenant, intent, policy decision, context, or capability set.

**Required negative tests:** tool substitution; argument mutation; tenant/subject swap; policy/version swap; capability expansion.

### INV-008 — Provenance defaults to untrusted

Missing, unknown, unverifiable, or model-asserted provenance receives no trusted classification. Trust upgrades require an authorized, verifiable host path.

**Required negative tests:** omitted provenance; unknown issuer; invalid attestation; model-claimed trusted source; trusted transport with untrusted content.

## Lifetime, replay, and execution

### INV-009 — Authorization expires

Every authorization has finite validity tied to a trusted time contract. Expired, not-yet-valid, or temporally unverifiable authorization is rejected.

**Required negative tests:** expiry boundary; future issuance; clock rollback/skew; unavailable trusted time.

### INV-010 — Approval and authorization are single use

Each approval response and authorization may satisfy at most one logical operation. Consumption is atomic under concurrency; failed or indeterminate consumption never permits execution.

**Required negative tests:** sequential replay; concurrent double consumption; process restart; storage failure; reused challenge response.

### INV-011 — Execution requires a valid authorization artifact

The host executor performs no protected side effect without independently verifying an exact-match, unexpired, unconsumed authorization and atomically consuming it.

**Required negative tests:** absent/forged/corrupt artifact; decision substituted for artifact; mismatch; consumption failure; verification bypass attempt.

### INV-012 — Execution remains outside SecureToolKit

Core modules do not accept executable closures, tool endpoints, or generic side-effect callbacks and never invoke a tool.

**Required negative tests:** API/module dependency checks preventing executor linkage; adapter attempting to expose execution authority to core.

## Capability and registry integrity

### INV-013 — Capabilities cannot escalate

Granted capabilities are the exact intersection of the registered tool maximum,
authenticated host authority, user intent, requested scope, and policy result.
Unknown or incomparable capabilities deny.

**Required negative tests:** excess request; definition mismatch; host-scope excess; unknown capability; constraint widening.

### INV-014 — Tool identity is unambiguous and version-bound

Registry lookup resolves exactly one immutable definition snapshot. Collisions, aliases without canonical binding, stale versions, and substitutions deny.

**Required negative tests:** duplicate registration; Unicode/confusable identifier; alias collision; retired/stale definition; version omission.

## Audit and secrecy

### INV-015 — Audit events are tamper-evident

Security transitions produce ordered, correlated events with integrity links sufficient to detect modification, insertion, and reordering within the defined audit scope. Gaps, truncation, and anchoring limitations are explicit.

**Required negative tests:** mutate/reorder/insert events; break chain; wrong sequence; unknown event version; unavailable required audit sink.

### INV-016 — Audit minimizes sensitive content

Secrets and raw prompts are excluded by default. Arguments use approved redaction, classification, or commitments; diagnostic text cannot leak raw untrusted input.

**Required negative tests:** secret argument; raw prompt/tool output; malicious newline/control content; error-description leakage.

## Operational failure

### INV-017 — Required security facilities never silently downgrade

Unavailable verification, canonicalization, trusted time, atomic consumption, secure storage, cryptography, confirmation, or required audit behavior causes denial or an explicit unavailable result, never a weaker path.

**Required negative tests:** inject each dependency failure and verify no authorization/execution path becomes reachable.

## RC0.1 exact-binding guarantees

### INV-018 — Schema and tool continuity are exact

Schema ID/version and tool ID/version are insufficient. Registry, canonical
request, evaluation input, decision, and authorization retain and compare the
complete immutable schema and tool-definition values. Same-identity substitution
fails closed.

### INV-019 — Resource authority originates in validated arguments

Every authorized resource is derived from a reviewed typed schema node in the
exact canonical request. Requested resources equal that derived set and remain
within authenticated host authority, intent, and policy. Host assertions alone
cannot create resource authority.

### INV-020 — Host authority is capability-bound

One opaque host capability boundary binds authority validation, attestations,
evaluation, authorization issuance, and authorization validation. A parallel
same-identity boundary is not equivalent. The host must withhold the genuine
boundary from untrusted same-process code.

### INV-021 — Empty policy operands are never permissive

Every collection-valued policy predicate rejects an empty operand at publication.
Empty capability authority or intent scopes reject construction. Exact resource
scopes may be empty only under INV-024. Empty policy constraints mean no
authority and cannot satisfy a nonempty request.

## RC0.2 protocol-composition guarantees

### INV-022 — Host authority domains close at every transition

Proposal assessment, role authority, attestation, evaluation input, policy
snapshot, policy decision, authorization issuance, and validation must prove the
same genuine `HostCapabilityBoundary` at their own transition. A later-phase
check cannot legitimize a mixed-domain intermediate state.

### INV-023 — Proposal assessment and lineage remain continuous

The exact privacy-safe host assessment identity, raw `ProposalID`, expected
provenance IDs, expected influence collection IDs, and host domain remain bound
to the complete `CanonicalRequest`, `EvaluationInput`, `PolicyDecision`, and
`Authorization`. Phase 1 proposal provenance and influence are untrusted
declarations and cannot upgrade trust.

### INV-024 — Empty resource authority is exact, never wildcard

For a genuinely resource-free canonical request, host, intent, request, policy,
and effective authorization resource sets may be exactly empty. Empty means no
resource authority. A nonempty canonical resource set cannot be paired with an
empty requested, intended, or host ceiling.

### INV-025 — Authorization identity is independently expected

Validation compares the artifact's `AuthorizationID` to a host-supplied expected
ID that is not derived from the artifact under validation. Self-consistency,
identifier equality, and syntax do not claim uniqueness, authenticity,
reservation, or consumption.

### INV-026 — Policy content continuity is exact

A decision retains the complete exact immutable `PolicyDefinition` and
`PolicySnapshot`, including host-domain identity. Same-ID/version content
substitution rejects even when the changed content would not affect the observed
decision. Re-evaluation remains defense in depth.

### INV-027 — Future consumption identity is complete and non-consuming

Successful validation returns a complete structural
`AuthorizationConsumptionBinding` covering the logical authorization. The value
is not a receipt, reservation, store operation, uniqueness proof, or consumption.
A future store must compare the complete binding atomically rather than keying on
replay or consumption IDs alone.

### INV-028 — Host authority is role-specific and non-broadening

Role-specific authorities may compose only inside one host domain and with one
exact entitlement ceiling. Each attestation binds its exact issuer authority.
Duplicate role issuers, conflicting ceilings, cross-role issuance, and
cross-domain composition reject. Composition never unions entitlement.

### INV-029 — Freshness obligations are explicit and measurable

`maximumEvaluationAgeSeconds` is positive, bounded, and checked between explicit
evaluation and issuance times. Zero, excess, future evaluation, or over-age
issuance rejects. No ambient or trusted clock is implied.

### INV-030 — Version transitions never trap

Every successor check rejects before positive-generation arithmetic can overflow.
Aggregate artifact limits reject without truncation or partial publication.

### INV-031 — Canonical bytes are not complete protocol equality

Canonicalization v1 commits only its documented registry/tool/schema identities
and canonical argument value encoding. Complete `CanonicalRequest` structural
equality additionally binds full definition/schema and proposal assessment.
Future approvals, audit commitments, signatures, hashes, and portable artifacts
must bind a complete versioned envelope or introduce a new encoding version.
