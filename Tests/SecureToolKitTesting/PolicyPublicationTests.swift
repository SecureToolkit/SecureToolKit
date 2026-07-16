import SecureToolKitCore
import XCTest

final class PolicyPublicationTests: XCTestCase {
    func testValidPolicyIdentifier() throws {
        XCTAssertEqual(try PolicyID(validating: "finance-policy-1").rawValue, "finance-policy-1")
    }

    func testInvalidPolicyIdentifierRejectsUppercase() {
        assertPolicyPublicationError(.invalidPolicyID) { _ = try PolicyID(validating: "Finance") }
    }

    func testInvalidPolicyIdentifierRejectsUnicode() {
        assertPolicyPublicationError(.invalidPolicyID) { _ = try PolicyID(validating: "policу") }
    }

    func testInvalidPolicyIdentifierRejectsEdgeHyphen() {
        assertPolicyPublicationError(.invalidPolicyID) { _ = try PolicyID(validating: "-policy") }
    }

    func testPolicyVersionIsPositive() {
        assertPolicyPublicationError(.invalidPolicyVersion) { _ = try PolicyVersion(generation: 0) }
    }

    func testPolicyVersionTextIsCanonical() {
        assertPolicyPublicationError(.invalidPolicyVersion) {
            _ = try PolicyVersion(validating: "01")
        }
    }

    func testRuleIdentifierIsValidated() {
        assertPolicyPublicationError(.invalidRuleID) { _ = try PolicyRuleID(validating: "rule_1") }
    }

    func testDecisionIdentifierIsValidated() {
        assertPolicyPublicationError(.invalidDecisionID) { _ = try DecisionID(validating: "") }
    }

    func testEmptyPolicyRejects() throws {
        assertPolicyPublicationError(.emptyRuleSet) {
            _ = try PolicyDefinition(
                id: phase5PolicyID,
                version: phase5PolicyVersion,
                lifecycle: .active,
                rules: []
            )
        }
    }

    func testDuplicateRuleRejects() throws {
        let rule = try phase5Rule()
        assertPolicyPublicationError(.duplicateRule) {
            _ = try PolicyDefinition(
                id: phase5PolicyID,
                version: phase5PolicyVersion,
                lifecycle: .active,
                rules: [rule, rule]
            )
        }
    }

    func testDuplicatePolicyRejectsAtPublication() throws {
        let policy = try phase5Policy()
        var draft = PolicyDraft()
        try draft.add(policy)
        try draft.add(policy)
        assertPolicyPublicationError(.duplicatePolicy) {
            _ = try draft.publishInitial(
                id: phase5SnapshotID,
                authority: phase4Authority(),
                capabilityBoundary: phase4HostCapabilityBoundary
            )
        }
    }

    func testEquivalentInsertionOrderPublishesEqualSnapshot() throws {
        let first = try phase5Rule(id: "a-rule")
        let second = try phase5Rule(id: "b-rule")
        let a = try phase5Snapshot(policies: [phase5Policy(rules: [first, second])])
        let b = try phase5Snapshot(policies: [phase5Policy(rules: [second, first])])
        XCTAssertEqual(a, b)
    }

    func testRulesAreSortedByExactIdentifier() throws {
        let policy = try phase5Policy(rules: [
            phase5Rule(id: "z-rule"), phase5Rule(id: "a-rule"),
        ])
        XCTAssertEqual(policy.rules.map(\.id.rawValue), ["a-rule", "z-rule"])
    }

    func testSnapshotExactLookupReturnsPolicy() throws {
        let snapshot = try phase5Snapshot()
        XCTAssertEqual(
            try snapshot.lookup(id: phase5PolicyID, version: phase5PolicyVersion).id, phase5PolicyID
        )
    }

    func testSnapshotUnknownVersionRejectsExactLookup() throws {
        let snapshot = try phase5Snapshot()
        XCTAssertThrowsError(
            try snapshot.lookup(id: phase5PolicyID, version: PolicyVersion(generation: 2)))
    }

    func testRetiredPolicyRejectsExactLookupButCanBeInspected() throws {
        let snapshot = try phase5Snapshot(policies: [phase5Policy(lifecycle: .retired)])
        XCTAssertThrowsError(try snapshot.lookup(id: phase5PolicyID, version: phase5PolicyVersion))
        XCTAssertEqual(
            snapshot.inspect(id: phase5PolicyID, version: phase5PolicyVersion)?.lifecycle, .retired)
    }

    func testSuccessorRequiresExactNextSnapshotVersion() throws {
        let initial = try phase5Snapshot()
        var draft = PolicyDraft()
        try draft.add(phase5Policy())
        assertPolicyPublicationError(.snapshotVersionMismatch) {
            _ = try draft.publishSuccessor(
                id: phase5SnapshotID,
                version: PolicySnapshotVersion(3),
                previous: initial,
                authority: phase4Authority(),
                capabilityBoundary: phase4HostCapabilityBoundary
            )
        }
    }

    func testSuccessorCanRetireWithoutMutatingOldSnapshot() throws {
        let initial = try phase5Snapshot()
        var draft = PolicyDraft()
        try draft.add(phase5Policy(lifecycle: .retired))
        assertPolicyPublicationError(.policyPublicationRejected) {
            _ = try draft.publishSuccessor(
                id: phase5SnapshotID,
                version: PolicySnapshotVersion(2),
                previous: initial,
                authority: phase4Authority(),
                capabilityBoundary: HostCapabilityBoundary()
            )
        }
        let successor = try draft.publishSuccessor(
            id: phase5SnapshotID,
            version: PolicySnapshotVersion(2),
            previous: initial,
            authority: phase4Authority(),
            capabilityBoundary: phase4HostCapabilityBoundary
        )
        XCTAssertEqual(initial.policies[0].lifecycle, .active)
        XCTAssertEqual(successor.policies[0].lifecycle, .retired)
    }
}
