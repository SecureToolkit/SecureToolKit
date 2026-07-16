import SecureToolKitCore
import XCTest

let phase5PolicyID = try! PolicyID(validating: "default-policy")
let phase5PolicyVersion = try! PolicyVersion(generation: 1)
let phase5SnapshotID = try! PolicySnapshotID(validating: "policy-snapshot")

func phase5Constraint(
    capabilities: [CapabilityID] = [.financialTransfer],
    resources: [ResourceID] = [ResourceID(rawValue: "invoice-1042")]
) throws -> PolicyScopeConstraint {
    try PolicyScopeConstraint(capabilities: capabilities, resources: resources)
}

func phase5Rule(
    id: String = "allow-rule",
    condition: PolicyCondition? = nil,
    effect: PolicyEffect = .allow,
    reason: PolicyReasonCode = .allowRuleMatched,
    constraints: PolicyScopeConstraint? = nil,
    obligations: [PolicyObligation] = []
) throws -> PolicyRule {
    let fixture = try Phase4Fixture()
    return try PolicyRule(
        id: PolicyRuleID(validating: id),
        condition: condition ?? .predicate(.exactToolID(fixture.lookup.definition.toolID)),
        effect: effect,
        reason: reason,
        constraints: effect == .deny ? constraints : (constraints ?? (try phase5Constraint())),
        obligations: obligations
    )
}

func phase5Policy(
    lifecycle: PolicyLifecycleState = .active,
    rules: [PolicyRule]? = nil,
    id: PolicyID = phase5PolicyID,
    version: PolicyVersion = phase5PolicyVersion
) throws -> PolicyDefinition {
    let resolvedRules: [PolicyRule]
    if let rules {
        resolvedRules = rules
    } else {
        resolvedRules = [try phase5Rule()]
    }
    return try PolicyDefinition(
        id: id,
        version: version,
        lifecycle: lifecycle,
        rules: resolvedRules
    )
}

func phase5Snapshot(
    policies: [PolicyDefinition]? = nil,
    id: PolicySnapshotID = phase5SnapshotID,
    capabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary
) throws -> PolicySnapshot {
    var draft = PolicyDraft()
    let resolvedPolicies: [PolicyDefinition]
    if let policies {
        resolvedPolicies = policies
    } else {
        resolvedPolicies = [try phase5Policy()]
    }
    for policy in resolvedPolicies {
        try draft.add(policy)
    }
    return try draft.publishInitial(
        id: id,
        authority: phase4Authority(capabilityBoundary: capabilityBoundary),
        capabilityBoundary: capabilityBoundary
    )
}

func phase5Decision(
    rules: [PolicyRule]? = nil,
    input: EvaluationInput? = nil,
    lifecycle: PolicyLifecycleState = .active
) throws -> PolicyDecision {
    let fixture = try Phase4Fixture()
    let snapshot = try phase5Snapshot(policies: [
        phase5Policy(lifecycle: lifecycle, rules: rules)
    ])
    return try PolicyEvaluator.evaluate(
        decisionID: DecisionID(validating: "decision-1"),
        input: input ?? fixture.evaluationInput(),
        snapshot: snapshot,
        hostCapabilityBoundary: phase4HostCapabilityBoundary,
        policyID: phase5PolicyID,
        policyVersion: phase5PolicyVersion
    )
}

func assertPolicyPublicationError(
    _ reason: PolicyPublicationFailure,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ operation: () throws -> Void
) {
    XCTAssertThrowsError(try operation(), file: file, line: line) { error in
        guard let policyError = error as? PolicyPublicationError else {
            return XCTFail("Expected PolicyPublicationError", file: file, line: line)
        }
        XCTAssertEqual(policyError.reason, reason, file: file, line: line)
    }
}
