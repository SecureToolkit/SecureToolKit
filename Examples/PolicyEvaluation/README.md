# Policy Evaluation

> **Explanatory documentation only.** This example is non-normative and does
> not perform Authorization, confirmation, Consumption, or Execution.

## What problem does this example address?

This example shows deterministic Phase 5 policy publication and evaluation over
an already controlled `EvaluationInput`. Policy can deny, require confirmation,
or produce an eligible allow decision; it cannot execute a tool.

## Why this flow?

Policy definitions must be validated and published through an authenticated
Host administration path before evaluation. Exact snapshot and version binding
then makes the decision reproducible and prevents model-controlled policy or
latest-version fallback.

## Architecture diagram

```mermaid
flowchart LR
    A["Authenticated policy administrator"] --> D["PolicyDraft"]
    B["Retained Host boundary"] --> S["PolicySnapshot"]
    D --> S
    I["Exact EvaluationInput"] --> E["PolicyEvaluator"]
    S --> E
    B --> E
    E --> X["deny"]
    E --> C["requireConfirmation"]
    E --> L["allow evidence"]
```

## Sequence diagram

```mermaid
sequenceDiagram
    participant Admin as Authenticated Host admin
    participant Draft as PolicyDraft
    participant Snapshot as PolicySnapshot
    participant Host
    participant Evaluator as PolicyEvaluator

    Admin->>Draft: add validated PolicyDefinition
    Admin->>Snapshot: publish with policy authority + Host boundary
    Snapshot-->>Admin: immutable snapshot
    Host->>Evaluator: exact input + snapshot + policy version + boundary
    Evaluator-->>Host: deterministic PolicyDecision
```

## Minimal Swift snippets

The condition language is closed and typed. Every non-deny rule supplies an
explicit scope ceiling.

```swift
import SecureToolKitCore

let scope = try PolicyScopeConstraint(
    capabilities: [.communicationExternal],
    resources: [ResourceID(rawValue: "recipient-7")]
)

let rule = try PolicyRule(
    id: PolicyRuleID(validating: "confirm-external-message"),
    condition: .predicate(.sideEffectIs(.externalCommunication)),
    effect: .requireConfirmation,
    reason: .confirmationRuleMatched,
    constraints: scope,
    obligations: [.requireConfirmation]
)

let policy = try PolicyDefinition(
    id: PolicyID(validating: "enterprise-default"),
    version: PolicyVersion(generation: 1),
    lifecycle: .active,
    rules: [rule]
)
```

Only an authenticated Host administration path should publish the snapshot.

```swift
var draft = PolicyDraft()
try draft.add(policy)

let snapshot = try draft.publishInitial(
    id: PolicySnapshotID(validating: "production-policy"),
    authority: policyAdministrationAuthority,
    capabilityBoundary: hostBoundary
)

let decision = try PolicyEvaluator.evaluate(
    decisionID: DecisionID(validating: "decision-message-7"),
    input: evaluationInput,
    snapshot: snapshot,
    hostCapabilityBoundary: hostBoundary,
    policyID: policy.id,
    policyVersion: policy.version
)
```

The result is immutable policy evidence. A confirmation outcome must enter the
Phase 7 lifecycle; an allow outcome still requires an issuer.

## Expected lifecycle

1. Authenticated Host configuration creates bounded rules.
2. `PolicyDraft` collects complete definitions without granting authority.
3. Publication validates the entire draft and returns an immutable snapshot.
4. The Host selects an exact policy ID and version.
5. `PolicyEvaluator` evaluates every applicable rule against one exact input.
6. Deny takes precedence over confirmation, which takes precedence over allow.
7. Scope is the intersection of all matched non-deny contributions.
8. The `PolicyDecision` is passed to the appropriate later transition.

## Threats prevented

- Missing, unknown, or retired policy fails closed.
- No-match and indeterminate evidence deny.
- Exact policy versioning prevents latest-version substitution.
- Full-rule evaluation prevents first-match ordering from changing authority.
- Intersection-only constraints prevent capability or resource union.
- Bounded typed predicates prevent arbitrary executable policy logic.

## Common mistakes

- Letting model-controlled code publish or select administrative policy.
- Treating an allow decision as Authorization.
- Omitting constraints from a non-deny rule.
- Using empty scope as a wildcard; empty permits nothing.
- Assuming rule insertion order changes precedence.
- Adding dynamic predicates, callbacks, or ambient-time reads.

## Related documentation

- [Complete Phase 5 example](../PHASE_5.md)
- [Phase 5 decisions](../../docs/PHASE_5_DECISIONS.md)
- [Policy architecture](../../ARCHITECTURE.md)
- [Human Confirmation example](../HumanConfirmation/README.md)
- [Basic Authorization example](../BasicAuthorization/README.md)
