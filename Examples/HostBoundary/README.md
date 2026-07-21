# Host Boundary

> **Explanatory documentation only.** This is not authentication,
> cryptographic isolation, process isolation, or a production bootstrap design.

## What problem does this example address?

`HostCapabilityBoundary` is an opaque in-process capability. Equality is object
identity. The Host creates one instance in authenticated bootstrap code,
withholds it from untrusted components, and uses that same instance throughout
authority validation, policy publication/evaluation, issuance, confirmation,
and validation.

## Why this flow?

Descriptive authority IDs are data and can be copied. Requiring continuity of
one retained opaque boundary prevents a parallel Host domain from substituting
look-alike authority claims in later security transitions.

## Architecture diagram

```mermaid
flowchart LR
    B["Authenticated bootstrap"] --> K["One HostCapabilityBoundary"]
    K --> A["Validated HostAuthority"]
    K --> P["Policy publication and evaluation"]
    K --> I["Authorization issuance"]
    K --> C["Confirmation authority"]
    K --> V["Validation"]
    U["Model / plugin / retrieved content"] -. "must not receive" .-> K
    P2["Parallel boundary"] --> R["Reject mismatch"]
```

## Sequence diagram

```mermaid
sequenceDiagram
    participant Bootstrap as Authenticated bootstrap
    participant Boundary as HostCapabilityBoundary
    participant Authority as HostAuthorityValidator
    participant Core as SecureToolKit transition
    participant Plugin as Untrusted plugin

    Bootstrap->>Boundary: create once
    Bootstrap->>Authority: validate claim with exact boundary
    Authority-->>Bootstrap: bound HostAuthority
    Bootstrap->>Core: bound authority + same boundary
    Core-->>Bootstrap: controlled result
    Plugin--xBoundary: boundary is withheld
```

## Minimal Swift snippets

The claim is untrusted configuration until an authenticated Host path validates
it against the retained boundary.

```swift
import SecureToolKitCore

let hostBoundary = HostCapabilityBoundary()

let authorityClaim = HostAuthorityClaim(
    id: try HostAuthorityID(validating: "host-authentication"),
    roles: [.authenticationAuthority],
    scope: try HostAuthorityScope(
        capabilities: [.dataRead],
        resources: [ResourceID(rawValue: "report-2026")]
    )
)

let hostAuthority = try HostAuthorityValidator.validate(
    authorityClaim,
    capabilityBoundary: hostBoundary
)
```

Later public transitions receive the same opaque instance:

```swift
let decision = try PolicyEvaluator.evaluate(
    decisionID: DecisionID(validating: "decision-report-read"),
    input: evaluationInput,
    snapshot: policySnapshot,
    hostCapabilityBoundary: hostBoundary,
    policyID: policyID,
    policyVersion: policyVersion
)
```

Creating a visually identical replacement is not recovery:

```swift
let parallelBoundary = HostCapabilityBoundary()

// A value bound to `hostBoundary` rejects when a later transition receives
// `parallelBoundary`, even when all descriptive IDs and scope values match.
```

## Expected lifecycle

1. Authenticated bootstrap creates one boundary instance.
2. Bootstrap validates least-authority role claims against that instance.
3. Controlled context, policy, Authorization, and confirmation values retain
   the boundary identity indirectly.
4. Every later authority-sensitive public transition receives the same
   independently retained boundary.
5. The Host keeps the boundary out of model, plugin, document, and tool-output
   paths.
6. Restart and cross-process recovery require new authenticated bootstrap; this
   API is not a portable cryptographic token.

## Threats prevented

- Same descriptive Host IDs from a parallel domain cannot substitute.
- Artifact content cannot reconstruct the retained Host capability.
- Model output cannot create authenticated Host authority by supplying IDs.
- Capability and resource ceilings remain tied to authenticated bootstrap.
- Authentication, policy administration, intent capture, and confirmation roles
  remain explicit rather than inferred.

## Common mistakes

- Creating a new boundary for every request or every validator call.
- Passing the boundary to model-facing plugins or untrusted adapters.
- Treating boundary construction as user authentication.
- Treating `HostAuthorityClaim` as already trusted authority.
- Assuming equal hashes or equal descriptive fields make boundaries identical.
- Serializing or persisting the boundary as if it were a cryptographic token.

## Related documentation

- [Phase 4 example](../PHASE_4.md)
- [Phase 4 decisions](../../docs/PHASE_4_DECISIONS.md)
- [RC0.1 authority remediation](../../docs/RC0_1_SECURITY_REMEDIATION.md)
- [Security model](../../SECURITY_MODEL.md)
- [Basic Authorization example](../BasicAuthorization/README.md)
- [Human Confirmation example](../HumanConfirmation/README.md)
