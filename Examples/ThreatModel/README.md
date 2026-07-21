# Threat Model Walkthrough

> **Explanatory documentation only.** These are synthetic attack sketches, not
> exploit code, a normative failure-precedence specification, or a claim that
> SecureToolKit replaces Host replay and Execution controls.

## What problem does this example address?

This example follows common substitutions through public validation APIs and
shows the expected fail-closed outcome.

## Why this flow?

Negative examples reveal whether independent expectations and exact bindings
survive adversarial mutation. Replay is shown separately because pure
validation intentionally succeeds again for equal inputs; only Host-owned
atomic Consumption can reject duplicate use.

## Architecture diagram

```mermaid
flowchart LR
    A["Mutated or replayed submission"] --> V["Exact validation"]
    E["Independent Host expectations"] --> V
    K["Retained Host boundary"] --> V
    T["Explicit time"] --> V
    V --> F["Stable privacy-safe failure"]
    V --> S["Success evidence"]
    S --> C["Host atomic Consumption"]
    C -->|duplicate| R["Reject replay"]
```

## Sequence diagram

```mermaid
sequenceDiagram
    participant Attacker
    participant Host
    participant Validator as SecureToolKit validator
    participant Store as Host Consumption store

    Attacker->>Host: altered Authorization or binding
    Host->>Validator: submission + independent context + boundary + time
    Validator-->>Host: stable failure
    Attacker->>Host: valid submission reused
    Host->>Validator: same valid inputs
    Validator-->>Host: same successful validation evidence
    Host->>Store: atomically consume identity
    Store-->>Host: reject already consumed
```

## Attack matrix

| Attack | Boundary checked | Expected result |
|---|---|---|
| Argument mutation | Phase 6 Authorization Validation | Reject with `canonicalRequestMismatch` |
| Subject swap | Phase 7 exact identity validation | Reject with `subjectMismatch` |
| Parallel Host boundary | Any authority-sensitive Phase 7 transition | Reject with `hostAuthorityMismatch` |
| Validation at Confirmation expiry | Confirmation or Phase 7 Authorization Validation | Reject with `confirmationExpired` |
| Replay/Consumption identity mutation | Final binding construction or validation | Reject with `consumptionBindingMismatch` |
| Reuse of an unchanged valid binding | Host atomic Consumption | Validator remains non-consuming; Host store must reject the duplicate |

Stable failures expose no rejected value or free-form diagnostic.

## Minimal Swift snippets

### Argument mutation

The altered context below is constructed through the public
`AuthorizationValidationContext` initializer but contains a different canonical
request from the issued Authorization.

```swift
do {
    _ = try AuthorizationValidator.validate(
        authorization,
        hostCapabilityBoundary: hostBoundary,
        context: contextWithAlteredCanonicalRequest,
        evaluationTime: validationTime
    )
    assertionFailure("mutated arguments must not validate")
} catch let error as AuthorizationError {
    assert(error.reason == .canonicalRequestMismatch)
}
```

### Subject swap

```swift
let swapped = Phase7AuthorizationValidator.validate(
    authorization: authorization,
    submittedConsumptionBinding: consumptionBinding,
    context: contextForDifferentSubject,
    hostCapabilityBoundary: hostBoundary,
    validationTime: validationTime
)

assert(swapped.outcome == .failed)
assert(swapped.failure?.reason == .subjectMismatch)
assert(swapped.reference == nil)
```

### Host boundary mismatch

```swift
let parallelBoundary = HostCapabilityBoundary()
let wrongDomain = Phase7AuthorizationValidator.validate(
    authorization: authorization,
    submittedConsumptionBinding: consumptionBinding,
    context: retainedContext,
    hostCapabilityBoundary: parallelBoundary,
    validationTime: validationTime
)

assert(wrongDomain.failure?.reason == .hostAuthorityMismatch)
```

### Expired confirmation

```swift
let expired = Phase7AuthorizationValidator.validate(
    authorization: authorization,
    submittedConsumptionBinding: consumptionBinding,
    context: retainedContext,
    hostCapabilityBoundary: hostBoundary,
    validationTime: authorization.confirmation.artifactBinding.confirmationExpiresAt
)

assert(expired.failure?.reason == .confirmationExpired)
```

The expiry boundary is exclusive: validation exactly at expiry fails.

### Replay

```swift
let first = Phase7AuthorizationValidator.validate(
    authorization: authorization,
    submittedConsumptionBinding: consumptionBinding,
    context: retainedContext,
    hostCapabilityBoundary: hostBoundary,
    validationTime: validationTime
)

let repeated = Phase7AuthorizationValidator.validate(
    authorization: authorization,
    submittedConsumptionBinding: consumptionBinding,
    context: retainedContext,
    hostCapabilityBoundary: hostBoundary,
    validationTime: validationTime
)

assert(first == repeated) // Validation is intentionally repeatable.

// Host-owned behavior, not supplied by SecureToolKit:
// atomicConsumptionStore.consume(first.reference!.consumptionBinding)
// atomicConsumptionStore.consume(repeated.reference!.consumptionBinding) -> duplicate
```

The comments locate the Host obligation; they do not define or implement a
Consumption API.

## Expected lifecycle

1. The Host receives untrusted or potentially substituted evidence.
2. Independently retained expectations are loaded without reading trust roots
   from the submission.
3. The exact public validator receives the genuine boundary and explicit time.
4. A mismatch returns or throws one stable privacy-safe failure with no partial
   success value.
5. Equal valid inputs may validate repeatedly with equal results.
6. The Host atomically consumes the complete identity in durable state.
7. A duplicate Consumption attempt fails before Execution.

## Threats prevented

- Argument, tool, schema, policy, subject, session, and scope substitutions are
  detected by exact binding checks.
- Parallel Host domains cannot substitute by reusing descriptive identifiers.
- Expired confirmation cannot satisfy current validation.
- Replay and Consumption identity mutation cannot create a matching final
  binding.
- Failure records avoid returning raw rejected prompts or arguments.

Duplicate execution is prevented only when the Host correctly implements
durable atomic Consumption and binds its executor to that success.

## Common mistakes

- Claiming that repeatable validation detects replay.
- Mutating test expectations together with the submitted artifact.
- Comparing only IDs instead of complete controlled values.
- Treating missing or unknown failures as permission to continue.
- Logging the raw rejected value next to a safe failure reason.
- Skipping atomic Consumption because validation just succeeded.

## Related documentation

- [Threat model](../../THREAT_MODEL.md)
- [Security model](../../SECURITY_MODEL.md)
- [Security invariants](../../SECURITY_INVARIANTS.md)
- [Phase 7 test matrix](../../docs/PHASE_7_TEST_MATRIX.md)
- [Validation example](../Validation/README.md)
- [Host Boundary example](../HostBoundary/README.md)
