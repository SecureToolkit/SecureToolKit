# ADR-0030: Controlled Authorization Artifacts and Issuance

- Status: Accepted
- Date: 2026-07-15

## Context

A policy allow result is evidence, not authority. Public artifact construction
would let untrusted application paths fabricate apparent permission.

## Decision

`Authorization` is an immutable `Sendable` value with no public initializer.
`AuthorizationIssuer` is its only construction path and performs all Phase 6
precondition checks. The host is responsible for restricting issuer access to
authenticated control flow. Issuance has no side effects and creates no execution
capability.

## Consequences

Callers can inspect and validate issued values but cannot construct them through
the public API. A compromised host remains outside the guarantee. Cryptographic
authenticity is not claimed.

## RC0.1 amendment

Issuance requires possession of the exact opaque host capability boundary bound
to the evaluation input. A parallel boundary cannot issue over an existing input.
This is an in-process capability contract, not cryptographic authentication.
