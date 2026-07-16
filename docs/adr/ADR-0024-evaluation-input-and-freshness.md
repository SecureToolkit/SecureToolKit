# ADR-0024: Evaluation Input and Freshness Binding

- **Status:** Accepted for Phase 4
- **Date:** 2026-07-15

## Context

Future deterministic policy requires one immutable input whose request,
identity, intent, lineage, completeness, and freshness agree. Hidden time or a
partial value after mismatch would create TOCTOU and confused-deputy paths.

## Decision

Use explicit bounded Unix-epoch seconds and validity intervals with inclusive
not-before and exclusive expiry. Every validator receives evaluation time as an
argument; no clock, locale, timezone, or process state is read. Time is supplied
data, not trusted-time proof.

`EvaluationInput` has no public initializer. Its validator binds the exact
`CanonicalRequest`, matching tool reference, intent, context, requested
capability/resource scope, provenance, influences, applicable attestations,
input version, evaluation time, and renewal generation. It rechecks freshness
and exact subject/tenant/session/scope compatibility. Any mismatch returns no
partial value.

Requested capabilities/resources must be subsets of explicit intent, and
capabilities must remain within the registered maximum. This is not final policy
intersection or resource entitlement.

## Consequences

- Exact-request mutation and registry/tool/version substitution reject.
- Stale attestations cannot remain usable merely because an earlier validator
  accepted them.
- Equivalent input permutations produce equal ordered values.
- Argument-to-resource semantics and final authority remain Phase 5 work.
- Trusted clock, rollback resistance, cryptographic commitments, and
  authorization expiry remain Phase 6 work.

## Alternatives considered

- **Read `Date()` internally:** rejected because ambient time breaks explicit
  determinism and does not establish trusted time.
- **Store only a request digest:** rejected because Phase 4 implements no hashing
  and Phase 3 already defines exact canonical meaning.
- **Return partial input with warnings:** rejected because missing or mismatched
  security facts must fail closed.

## RC0.1 amendment

The prior deferral of argument-to-resource semantics is closed. Requested
resources must exactly equal resources derived by reviewed Phase 3 schema kinds,
and both capabilities and resources must remain inside authenticated host
authority. Exact tool-reference and schema equality replace partial ID matching.

ADR-0036 and ADR-0037 further require independent host-domain proof and exact
proposal-assessment/lineage continuity at complete input construction.
