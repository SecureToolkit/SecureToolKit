# ADR-0021: Security Context and Host Attestations

- **Status:** Accepted for Phase 4
- **Date:** 2026-07-15

## Context

Authenticated identity, tenant, session, assurance, and delegation originate in
the host, but Phase 4 cannot adopt a cryptographic trust root or identity-provider
adapter. A plain public memberwise initializer could be mistaken for proof.

## Decision

Separate public raw claims from controlled validated values. `HostAuthority`,
`ValidatedHostAttestation`, and `SecurityContext` have no public initializer.
Host authority configuration uses a narrow deterministic validator, following
the Phase 2 publication pattern; integrations must restrict that call to an
authenticated host path.

Attestations bind exact issuer, role, structural fact, subject, tenant, session
state, and validity. Context and intent facts commit to every security-relevant
claimed value, so reusing an ID cannot substitute assurance, methods, target,
scope, freshness, or renewal. The five roles map one-to-one to authentication,
intent, provenance, influence collection, and delegation fact categories. Role,
value, issuer, scope, and freshness mismatch reject.

Security context contains a closed unordered assurance classification, bounded
closed authentication-method categories, and optional delegation ID. Delegation
requires separate matching delegation evidence. It stores no credential or
secret.

## Consequences

- Ordinary construction cannot directly produce validated identity/context.
- A configured role cannot attest a different fact category.
- Assurance is a host-attested label, not a platform guarantee or inferred rank.
- Session independence is explicit and must match everywhere; it is not a
  wildcard.
- Without cryptography, the library cannot authenticate the caller of the host
  validator. Incorrect integration exposure remains a material residual risk.

## Alternatives considered

- **Public trusted-value initializers:** rejected because they erase the trust
  boundary.
- **One omnipotent host role:** rejected because it violates least authority.
- **Signatures/trust stores now:** deferred to Phase 6 because algorithm,
  distribution, revocation, and key governance are unresolved.

## RC0.1 amendment

Host bootstrap now requires an opaque `HostCapabilityBoundary` and explicit
immutable `HostAuthorityScope`. Every validated attestation retains the exact
authority, and a complete evaluation rejects mixed boundaries. Parallel
same-identity authority chains cannot validate against the host-retained
boundary. Same-process capability theft remains a host residual risk.
