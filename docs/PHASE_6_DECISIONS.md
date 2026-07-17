# Phase 6 Decisions — Authorization

## RC0.1 issuance and validation boundary

Issuance and validation require the host-retained `HostCapabilityBoundary`.
Capability scope includes host authority; resource scope additionally requires
exact canonical argument-derived membership.

## Scope

Phase 6 implements immutable structural authorization evidence, controlled
issuance, exact validation, intersection-only scope, explicit lifetime, replay
identity, and a declarative atomic single-use consumption contract. It implements
no execution, confirmation behavior, persistence, replay store, networking,
hashing, cryptography, trust store, randomness, or trusted clock.

## Authority construction

`Authorization` has no public initializer. Only `AuthorizationIssuer.issue` can
construct it. The host must restrict access to that authority-sensitive entry
point to authenticated host control flow; SecureToolKit does not authenticate the
caller. A `.allow` `PolicyDecision` is necessary but never sufficient on its own.

Issuance fails closed unless the decision is `.allow`, binds the exact supplied
`EvaluationInput`, resolves the exact policy in the supplied policy snapshot,
resolves the exact tool in the supplied registry snapshot, matches canonical
request and identity facts, recomputes scope, and accepts a bounded lifetime.
Phase 5 decisions carry complete exact snapshot and selected-policy content.
Phase 6 compares that content and also re-evaluates against the supplied snapshot
as defense in depth. Observationally equivalent same-ID substitutions reject
without introducing cryptographic commitments.

## Exact binding

The artifact retains the complete exact `PolicyDecision`, `EvaluationInput`,
`CanonicalRequest`, `ToolDefinition`, `ToolRegistrySnapshot`, and
`PolicySnapshot`. It also repeats subject, tenant, session, and optional delegation
facts so validation can explicitly reject substitution. Value inequality in any
of those facts invalidates validation; there is no latest-version fallback.

## Obligation handling

- `requireConfirmation` rejects issuance because Phase 6 cannot confirm.
- `requireAuditEvent` rejects issuance because Phase 6 cannot prove that a future
  audit event exists.
- `maximumEvaluationAgeSeconds` requires a positive bounded age and compares the
  explicit issuance time with the exact bound Phase 4 evaluation time. Issuance
  and validation both enforce the same no-earlier-than and maximum-age relations.
- `requireSingleUseAuthorization` is represented by the mandatory
  `atomicSingleUseRequired` consumption contract; Phase 6 does not enforce it.
- `requireCompleteInfluenceBoundary` requires an exact matching validated complete
  boundary in the bound input.

This behavior is fail closed and is tested. Later phases must not reinterpret an
unsatisfied obligation as success.

## Intersection proof

Effective capabilities are exactly:

```text
definition maximum ∩ host authority ∩ intended scope ∩ requested scope ∩ policy-constrained scope
```

Effective resources are exactly:

```text
canonical argument resources ∩ host authority ∩ intended scope ∩ requested scope ∩ policy-constrained scope
```

The implementation filters existing requested values and never appends a value.
It then requires the recomputed result to equal the policy decision's constrained
scope. Scope is bounded, unique, and sorted. Empty means no authority.

## Lifetime and time

The host supplies `issuedAt` explicitly. It must not precede
`EvaluationInput.evaluationTime`; any maximum-evaluation-age obligation applies
independently. The host also supplies `expiresAt` and a maximum duration. Expiry is exclusive, must be after
issue, must not exceed the requested maximum, the global 3,600-second Phase 6
ceiling, intent expiry, context expiry, or any applicable attestation expiry.
Validation receives an explicit `EpochSeconds`; it reads no system clock. This is
time representation and comparison, not trusted-time infrastructure.

Validation binds `AuthorizationLifetime.issuedAt` exactly to the host's expected
lifetime, binds `AuthorizationFreshness.evaluationTime` exactly to the retained
evaluation input, rechecks `issuedAt >= evaluationTime`, and rechecks every
retained `maximumEvaluationAgeSeconds` obligation. A caller cannot replace or
remove that obligation because the complete policy decision and snapshot are
also exact expected validation inputs.

## Replay and consumption

The host supplies bounded `AuthorizationReplayID` and
`AuthorizationConsumptionID` values. They are identifiers, not randomness,
reservations, authenticity, or proof of uniqueness. Replay scope binds the
authorization, subject, tenant, session, delegation, and canonical request and
is correlation-only. The complete `AuthorizationConsumptionBinding` additionally
binds version/generation, exact host domain through controlled values,
request/tool/registry/policy content, effective scope, lifetime, replay ID, and
consumption ID.

`atomicSingleUseRequired` means the host must atomically record one successful
consumption before any future side effect. Phase 6 validation intentionally does
not consume: repeated validation produces the same result. There is no store or
restart/concurrency guarantee until a later explicitly approved integration.

## Validation

The host supplies an `AuthorizationValidationContext` containing an independently
expected `AuthorizationID`, all other exact expected values, and an explicit
validation time. `AuthorizationValidator` compares every
version, generation, policy, input, request, definition, snapshot, identity,
scope, lifetime, replay, and consumption binding. Success returns a controlled
reference, complete future consumption binding, and the consumption contract. It does not persist, consume, confirm,
or execute.

## Error privacy

`AuthorizationError` exposes only a closed reason, an optional closed field, and
an optional public limit. It never echoes raw arguments, prompts, rejected
identifiers, secrets, credentials, or evidence content.

## Deferred decisions

Cryptographic authenticity, wire formats, trusted time, replay persistence,
atomic storage, audit evidence, confirmation response binding, and host execution
integration remain outside Phase 6. No production deployment may claim tamper
resistance or enforced single use from the structural artifact alone.
