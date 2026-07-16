# ADR-0034: Replay Identity, Validation, and Consumption Contract

- Status: Accepted
- Date: 2026-07-15

## Context

Single-use authority requires an atomic host facility, but Phase 6 explicitly
excludes persistence and replay storage.

## Decision

Authorization binds host-supplied replay and consumption identities to exact
subject, tenant, session, delegation, request, and artifact scope. Validation is
pure and repeatable. Its result declares `atomicSingleUseRequired`; it does not
record or consume anything.

## Consequences

Phase 6 makes the integration requirement explicit without falsely claiming
replay prevention. Before any future side effect, a host must atomically enforce
the contract. Restart, concurrency, and storage behavior remain unimplemented.
