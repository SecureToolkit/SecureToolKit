# Phase 5 deterministic policy example

This pseudo-code starts with three already validated Phase 4 inputs. It performs
no model call, parsing, confirmation, authorization, execution, I/O, or persistence.

```swift
let transferInput: EvaluationInput = validatedTransferInput
let messageInput: EvaluationInput = validatedExternalMessageInput
let readInput: EvaluationInput = validatedReadInput
let hostCapabilityBoundary: HostCapabilityBoundary = retainedAuthenticatedHostBoundary

let transferScope = try PolicyScopeConstraint(
    capabilities: [.financialTransfer],
    resources: [ResourceID(rawValue: "account-42")]
)
let communicationScope = try PolicyScopeConstraint(
    capabilities: [.communicationExternal],
    resources: [ResourceID(rawValue: "recipient-7")]
)
let readScope = try PolicyScopeConstraint(
    capabilities: [.dataRead],
    resources: [ResourceID(rawValue: "report-2026")]
)

let transferDeny = try PolicyRule(
    id: PolicyRuleID(validating: "deny-unknown-transfer-influence"),
    condition: .all([
        .predicate(.sideEffectIs(.financial)),
        .predicate(.influenceBoundaryCompletenessIs(
            CollectionBoundaryID(validating: "proposal-collector"), .unknown
        )),
    ]),
    effect: .deny,
    reason: .influenceIncomplete
)
let messageConfirmation = try PolicyRule(
    id: PolicyRuleID(validating: "confirm-external-message"),
    condition: .predicate(.sideEffectIs(.externalCommunication)),
    effect: .requireConfirmation,
    reason: .confirmationRuleMatched,
    constraints: communicationScope,
    obligations: [.requireConfirmation, .requireAuditEvent]
)
let readAllow = try PolicyRule(
    id: PolicyRuleID(validating: "allow-verified-read"),
    condition: .all([
        .predicate(.sideEffectIs(.readOnly)),
        .predicate(.assuranceIsOneOf([.multiFactor, .phishingResistant])),
        .predicate(.provenanceTrustIsOneOf([.hostVerified])),
    ]),
    effect: .allow,
    reason: .allowRuleMatched,
    constraints: readScope,
    obligations: [.maximumEvaluationAgeSeconds(60)]
)

let policy = try PolicyDefinition(
    id: PolicyID(validating: "enterprise-default"),
    version: PolicyVersion(generation: 1),
    lifecycle: .active,
    rules: [transferDeny, messageConfirmation, readAllow]
)
var draft = PolicyDraft()
try draft.add(policy)
let snapshot = try draft.publishInitial(
    id: PolicySnapshotID(validating: "production-policy"),
    authority: policyAdministrationAuthority,
    capabilityBoundary: hostCapabilityBoundary
)
let exact = try snapshot.lookup(id: policy.id, version: policy.version)

let denied = try PolicyEvaluator.evaluate(
    decisionID: DecisionID(validating: "decision-transfer"), input: transferInput,
    snapshot: snapshot, hostCapabilityBoundary: hostCapabilityBoundary,
    policyID: exact.id, policyVersion: exact.version
)
let confirmation = try PolicyEvaluator.evaluate(
    decisionID: DecisionID(validating: "decision-message"), input: messageInput,
    snapshot: snapshot, hostCapabilityBoundary: hostCapabilityBoundary,
    policyID: exact.id, policyVersion: exact.version
)
let allowed = try PolicyEvaluator.evaluate(
    decisionID: DecisionID(validating: "decision-read"), input: readInput,
    snapshot: snapshot, hostCapabilityBoundary: hostCapabilityBoundary,
    policyID: exact.id, policyVersion: exact.version
)

// Reasons and obligations are stable. allowed.outcome == .allow is evidence only.
// It is not Authorization and nothing above executes a tool.
```

The host must keep publication unreachable from model-controlled code. A later
phase may consume decisions, but this example creates no approval challenge.
