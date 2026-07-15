import SecureToolKitCore
import XCTest

final class PolicyLimitsAndTimeTests: XCTestCase {
    func testDuplicateObligationRejects() {
        assertPolicyPublicationError(.duplicateObligation) {
            _ = try phase5Rule(obligations: [.requireAuditEvent, .requireAuditEvent])
        }
    }

    func testAllowWithoutExplicitConstraintRejects() throws {
        assertPolicyPublicationError(.contradictoryRule) {
            _ = try PolicyRule(
                id: PolicyRuleID(validating: "allow-rule"),
                condition: .predicate(.exactSubject(phase4Subject)),
                effect: .allow,
                reason: .allowRuleMatched
            )
        }
    }

    func testConfirmationWithoutExplicitConstraintRejects() throws {
        assertPolicyPublicationError(.contradictoryRule) {
            _ = try PolicyRule(
                id: PolicyRuleID(validating: "confirm-rule"),
                condition: .predicate(.exactSubject(phase4Subject)),
                effect: .requireConfirmation,
                reason: .confirmationRuleMatched
            )
        }
    }

    func testCapabilityConstraintLimitRejectsWithoutTruncation() {
        assertPolicyPublicationError(.excessiveCapabilities) {
            _ = try PolicyScopeConstraint(
                capabilities: Array(repeating: .dataRead, count: 17),
                resources: []
            )
        }
    }

    func testResourceConstraintLimitRejectsWithoutTruncation() {
        let resources = (0...32).map { ResourceID(rawValue: "resource-\($0)") }
        assertPolicyPublicationError(.excessiveResources) {
            _ = try PolicyScopeConstraint(capabilities: [], resources: resources)
        }
    }

    func testCompoundChildLimitRejectsWithoutTruncation() {
        let children = (0...16).map {
            PolicyCondition.predicate(.exactSubject(SubjectID(rawValue: "subject-\($0)")))
        }
        assertPolicyPublicationError(.excessiveChildren) {
            _ = try phase5Rule(condition: .all(children))
        }
    }

    func testConditionDepthLimitRejects() {
        var condition = PolicyCondition.predicate(.exactSubject(phase4Subject))
        for index in 0..<8 {
            condition = .all([
                condition,
                .predicate(.exactSubject(SubjectID(rawValue: "depth-\(index)"))),
            ])
        }
        assertPolicyPublicationError(.excessiveDepth) {
            _ = try phase5Rule(condition: condition)
        }
    }

    func testConditionNodeLimitRejectsWideTree() {
        let groups = (0..<16).map { group in
            PolicyCondition.any(
                (0..<4).map { child in
                    .predicate(.exactSubject(SubjectID(rawValue: "node-\(group)-\(child)")))
                })
        }
        assertPolicyPublicationError(.excessiveConditions) {
            _ = try phase5Rule(condition: .all(groups))
        }
    }

    func testMaximumIntentAgeIncludesExactBoundary() throws {
        let rule = try phase5Rule(condition: .predicate(.maximumIntentAge(10)))
        XCTAssertEqual(try phase5Decision(rules: [rule]).outcome, .allow)
    }

    func testMaximumIntentAgeRejectsOneSecondBeyondBoundary() throws {
        let rule = try phase5Rule(condition: .predicate(.maximumIntentAge(9)))
        XCTAssertEqual(try phase5Decision(rules: [rule]).outcome, .deny)
    }

    func testRuleLimitRejectsBeforeDuplicateInspection() throws {
        let rule = try phase5Rule()
        assertPolicyPublicationError(.excessiveRules) {
            _ = try PolicyDefinition(
                id: phase5PolicyID,
                version: phase5PolicyVersion,
                lifecycle: .active,
                rules: Array(repeating: rule, count: 129)
            )
        }
    }

    func testPolicyDraftLimitRejectsWithoutMutation() throws {
        var draft = PolicyDraft()
        for index in 0..<32 {
            try draft.add(phase5Policy(id: PolicyID(validating: "policy-\(index)")))
        }
        assertPolicyPublicationError(.excessivePolicies) {
            try draft.add(phase5Policy(id: PolicyID(validating: "policy-32")))
        }
        XCTAssertEqual(draft.count, 32)
    }

    func testEmptyCapabilityConstraintIsNotWildcard() throws {
        let rule = try phase5Rule(
            constraints: PolicyScopeConstraint(
                capabilities: [],
                resources: [ResourceID(rawValue: "invoice-1042")]
            ))
        XCTAssertEqual(try phase5Decision(rules: [rule]).outcome, .deny)
    }

    func testAssuranceSetOrderNormalizesDeterministically() throws {
        let a = try phase5Rule(
            condition: .predicate(.assuranceIsOneOf([.hardwareBound, .multiFactor])))
        let b = try phase5Rule(
            condition: .predicate(.assuranceIsOneOf([.multiFactor, .hardwareBound])))
        XCTAssertEqual(a, b)
    }

    func testConstraintResourceOrderNormalizesDeterministically() throws {
        let first = ResourceID(rawValue: "resource-a")
        let second = ResourceID(rawValue: "resource-b")
        XCTAssertEqual(
            try PolicyScopeConstraint(capabilities: [], resources: [second, first]),
            try PolicyScopeConstraint(capabilities: [], resources: [first, second])
        )
    }

    func testEvaluationTimePredicateUsesExplicitInputTime() throws {
        let rule = try phase5Rule(condition: .predicate(.evaluationTimeWithin(phase4Validity())))
        XCTAssertEqual(try phase5Decision(rules: [rule]).outcome, .allow)
    }
}
