import SecureToolKitCore
import XCTest

final class PolicyDecisionTests: XCTestCase {
    func testMatchingAllowProducesNonAuthoritativeAllowEvidence() throws {
        XCTAssertEqual(try phase5Decision().outcome, .allow)
    }

    func testNoMatchingAllowDenies() throws {
        let rule = try phase5Rule(
            condition: .predicate(.exactSubject(SubjectID(rawValue: "other"))))
        let decision = try phase5Decision(rules: [rule])
        XCTAssertEqual(decision.outcome, .deny)
        XCTAssertTrue(decision.reasons.contains(.noAllowRuleMatched))
    }

    func testMatchingDenyDominatesAllow() throws {
        let rules = try [
            phase5Rule(id: "allow-rule"),
            phase5Rule(id: "deny-rule", effect: .deny, reason: .denyRuleMatched),
        ]
        XCTAssertEqual(try phase5Decision(rules: rules).outcome, .deny)
    }

    func testMatchingConfirmationDominatesAllow() throws {
        let rules = try [
            phase5Rule(id: "allow-rule"),
            phase5Rule(
                id: "confirm-rule", effect: .requireConfirmation, reason: .confirmationRuleMatched),
        ]
        XCTAssertEqual(try phase5Decision(rules: rules).outcome, .requireConfirmation)
    }

    func testDenyDominatesConfirmation() throws {
        let rules = try [
            phase5Rule(id: "deny-rule", effect: .deny),
            phase5Rule(id: "confirm-rule", effect: .requireConfirmation),
        ]
        XCTAssertEqual(try phase5Decision(rules: rules).outcome, .deny)
    }

    func testAllThreeEffectsResolveToDeny() throws {
        let rules = try [
            phase5Rule(id: "allow-rule"),
            phase5Rule(id: "confirm-rule", effect: .requireConfirmation),
            phase5Rule(id: "deny-rule", effect: .deny),
        ]
        XCTAssertEqual(try phase5Decision(rules: rules).outcome, .deny)
    }

    func testConfirmationOnlyMatchingRuleRequiresConfirmation() throws {
        let rule = try phase5Rule(effect: .requireConfirmation)
        XCTAssertEqual(try phase5Decision(rules: [rule]).outcome, .requireConfirmation)
    }

    func testRuleInsertionOrderDoesNotAffectDecision() throws {
        let allow = try phase5Rule(id: "allow-rule")
        let deny = try phase5Rule(id: "deny-rule", effect: .deny)
        let a = try phase5Decision(rules: [allow, deny])
        let b = try phase5Decision(rules: [deny, allow])
        XCTAssertEqual(a.outcome, b.outcome)
        XCTAssertEqual(a.reasons, b.reasons)
        XCTAssertEqual(a.matchedRuleIDs, b.matchedRuleIDs)
    }

    func testMatchedRuleIdentifiersAreStableAndSorted() throws {
        let decision = try phase5Decision(rules: [
            phase5Rule(id: "z-rule"), phase5Rule(id: "a-rule"),
        ])
        XCTAssertEqual(decision.matchedRuleIDs.map(\.rawValue), ["a-rule", "z-rule"])
    }

    func testReasonsAreStableAndUnique() throws {
        let decision = try phase5Decision(rules: [
            phase5Rule(id: "a-rule", reason: .allowRuleMatched),
            phase5Rule(id: "b-rule", reason: .allowRuleMatched),
        ])
        XCTAssertEqual(decision.reasons, [.allowRuleMatched])
    }

    func testMissingPolicyDenies() throws {
        let fixture = try Phase4Fixture()
        let decision = try PolicyEvaluator.evaluate(
            decisionID: DecisionID(validating: "decision-1"),
            input: fixture.evaluationInput(),
            snapshot: phase5Snapshot(),
            hostCapabilityBoundary: phase4HostCapabilityBoundary,
            policyID: PolicyID(validating: "missing-policy"),
            policyVersion: phase5PolicyVersion
        )
        XCTAssertEqual(decision.outcome, .deny)
        XCTAssertEqual(decision.reasons, [.policyMissing])
    }

    func testUnknownPolicyVersionDenies() throws {
        let fixture = try Phase4Fixture()
        let decision = try PolicyEvaluator.evaluate(
            decisionID: DecisionID(validating: "decision-1"),
            input: fixture.evaluationInput(),
            snapshot: phase5Snapshot(),
            hostCapabilityBoundary: phase4HostCapabilityBoundary,
            policyID: phase5PolicyID,
            policyVersion: PolicyVersion(generation: 2)
        )
        XCTAssertEqual(decision.reasons, [.policyUnknown])
    }

    func testRetiredPolicyEvaluationDenies() throws {
        let decision = try phase5Decision(lifecycle: .retired)
        XCTAssertEqual(decision.outcome, .deny)
        XCTAssertEqual(decision.reasons, [.policyRetired])
    }

    func testDecisionBindsExactEvaluationInput() throws {
        let fixture = try Phase4Fixture()
        let input = try fixture.evaluationInput()
        XCTAssertEqual(try phase5Decision(input: input).evaluationInput, input)
    }

    func testDecisionBindsExactPolicySnapshotAndVersion() throws {
        let decision = try phase5Decision()
        XCTAssertEqual(decision.binding.snapshotID, phase5SnapshotID)
        XCTAssertEqual(decision.binding.policyVersion, phase5PolicyVersion)
    }

    func testDecisionCarriesCallerSuppliedCorrelationOnly() throws {
        XCTAssertEqual(try phase5Decision().id.rawValue, "decision-1")
    }

    func testAllowScopeEqualsRequestedScope() throws {
        let decision = try phase5Decision()
        XCTAssertEqual(decision.constrainedCapabilities, [.financialTransfer])
        XCTAssertEqual(decision.constrainedResources, [ResourceID(rawValue: "invoice-1042")])
    }

    func testDenyCarriesNoConstrainedScope() throws {
        let decision = try phase5Decision(rules: [phase5Rule(effect: .deny)])
        XCTAssertTrue(decision.constrainedCapabilities.isEmpty)
        XCTAssertTrue(decision.constrainedResources.isEmpty)
    }
}
