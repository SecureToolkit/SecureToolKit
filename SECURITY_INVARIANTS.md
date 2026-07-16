# Security Invariants

These guarantees are normative. Later phases must implement them and add negative tests proving that violating inputs are rejected. A phase cannot be complete while an applicable invariant lacks negative coverage.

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
Empty authority or intent scopes reject construction; empty policy constraints
mean no authority and cannot satisfy a nonempty request.
