# RC0.1 Security Remediation

## Scope

RC0.1 repairs accepted findings F-01 through F-06 only. It is not Phase 7 and
adds no confirmation, execution, persistence, networking, cryptography, hashing
commitment, trusted time, replay storage, or platform adapter.

## F-01 — Authenticated host authority

- **Root cause:** effective authorization scope omitted authenticated host
  capability and resource ceilings.
- **Architectural fix:** one exact `HostAuthority` now binds an opaque host
  capability boundary and immutable `HostAuthorityScope`. Phase 4 rejects scope
  outside those ceilings; policy and authorization explicitly intersect them.
- **Tests:** capability/resource broadening, exact intersection, cross-authority
  substitution, issuer boundary mismatch, and validator boundary mismatch.
- **Residual risk:** the host must protect the retained boundary from untrusted
  same-process code.

## F-02 — Argument/resource binding

- **Root cause:** `EvaluationScopeClaim.resources` was a host assertion unrelated
  to validated arguments.
- **Architectural fix:** the reviewed `FieldKind.resourceID` schema semantic
  derives exact resources during Phase 3 validation. `CanonicalRequest` retains
  them, Phase 4 requires exact equality, and authorization intersects them.
- **Tests:** typed resource extraction, plain-string nonbinding, distinct bytes,
  argument/request mismatch, and resource mutation.
- **Residual risk:** registry administrators must mark every authority-relevant
  resource argument correctly; an incorrect schema fails governance, not syntax.

## F-03 — Schema identity

- **Root cause:** schema ID and version could be reused with different content.
- **Architectural fix:** `ToolDefinition` owns the complete exact schema and
  `CanonicalRequest` retains it. Validation requires structural equality before
  canonicalization.
- **Tests:** same ID/version/different kind substitution and exact continuity.
- **Residual risk:** structural equality is in-memory and non-cryptographic.

## F-04 — Tool definition continuity

- **Root cause:** Phase 3 retained selected definition identifiers but not the
  exact immutable definition value.
- **Architectural fix:** `CanonicalRequest.toolReference` retains the complete
  snapshot-bound definition. Phase 4 compares the exact reference.
- **Tests:** same identity with changed metadata rejects; registry lifecycle and
  capability mutation coverage remains active.
- **Residual risk:** registry administrative authenticity remains a host concern.

## F-05 — Host authority bootstrap

- **Root cause:** public static validators could bootstrap internally coherent
  authority without an external capability identity.
- **Architectural fix:** authority bootstrap, attestation validation, policy
  publication, issuance, and authorization validation bind one opaque
  `HostCapabilityBoundary`.
  Parallel boundaries are unequal even when every descriptive ID is reused.
- **Tests:** same-claim/different-boundary attestation, Phase 4 input, issuance,
  and authorization validation substitution.
- **Residual risk:** Swift cannot isolate a plugin that obtains the genuine
  boundary in the same process. The host must enforce capability distribution.

## F-06 — Empty inclusion predicates

- **Root cause:** universal set checks made empty inclusion operands true, and
  one-of collections were incompletely validated.
- **Architectural fix:** every collection-valued predicate rejects empty,
  duplicate, or excessive operands during policy publication.
- **Tests:** one table-driven regression covers all eight collection predicates.
- **Residual risk:** none identified within the closed Phase 5 predicate model.

## Similar-pattern review

The review also checked exact snapshot/policy equality, same-ID fact bindings,
obligation handling, empty condition trees, empty authority scope, empty intent
scope, empty policy constraints, set intersections, provenance completeness,
and replay/consumption identity. Empty policy constraints remain deliberately
deny-only ceilings; empty authority and intent scopes reject construction.

## Status

| Finding | Status |
|---|---|
| F-01 | Resolved |
| F-02 | Resolved |
| F-03 | Resolved |
| F-04 | Resolved |
| F-05 | Resolved, with documented same-process capability residual risk |
| F-06 | Resolved |

On 2026-07-16, the official Swift 6.0 Ubuntu container completed package
description, build, 372 normal and verbose XCTest methods with zero failures,
strict formatter lint, Phase 1–6 structural checks, and `git diff --check`.
macOS validation remains pending.
