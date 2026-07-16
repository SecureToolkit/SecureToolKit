import SecureToolKitCore
import XCTest

final class PolicyConditionLineageTests: XCTestCase {
    func testAllMatchesWhenEveryChildMatches() throws {
        let condition = PolicyCondition.all([
            .predicate(.exactSubject(phase4Subject)),
            .predicate(.exactTenant(phase4Tenant)),
        ])
        XCTAssertEqual(
            try phase5Decision(rules: [phase5Rule(condition: condition)]).outcome, .allow)
    }

    func testAllDoesNotMatchWhenOneChildDoesNotMatch() throws {
        let condition = PolicyCondition.all([
            .predicate(.exactSubject(phase4Subject)),
            .predicate(.exactTenant(TenantID(rawValue: "other"))),
        ])
        XCTAssertEqual(try phase5Decision(rules: [phase5Rule(condition: condition)]).outcome, .deny)
    }

    func testAnyMatchesWhenOneChildMatches() throws {
        let condition = PolicyCondition.any([
            .predicate(.exactSubject(SubjectID(rawValue: "other"))),
            .predicate(.exactTenant(phase4Tenant)),
        ])
        XCTAssertEqual(
            try phase5Decision(rules: [phase5Rule(condition: condition)]).outcome, .allow)
    }

    func testAnyDoesNotMatchWhenNoChildMatches() throws {
        let condition = PolicyCondition.any([
            .predicate(.exactSubject(SubjectID(rawValue: "other"))),
            .predicate(.exactTenant(TenantID(rawValue: "other"))),
        ])
        XCTAssertEqual(try phase5Decision(rules: [phase5Rule(condition: condition)]).outcome, .deny)
    }

    func testEmptyCompoundRejects() {
        assertPolicyPublicationError(.invalidConditionTree) {
            _ = try phase5Rule(condition: .all([]))
        }
    }

    func testDuplicateConditionRejects() {
        let predicate = PolicyCondition.predicate(.exactSubject(phase4Subject))
        assertPolicyPublicationError(.invalidConditionTree) {
            _ = try phase5Rule(condition: .all([predicate, predicate]))
        }
    }

    func testConditionChildPermutationHasEqualMeaning() throws {
        let a = PolicyCondition.predicate(.exactSubject(phase4Subject))
        let b = PolicyCondition.predicate(.exactTenant(phase4Tenant))
        XCTAssertEqual(
            try phase5Rule(condition: .all([a, b])), try phase5Rule(condition: .all([b, a])))
    }

    func testIndeterminateStrictlyPropagatesThroughAny() throws {
        let condition = PolicyCondition.any([
            .predicate(.exactSubject(phase4Subject)),
            .predicate(.exactDelegationID(try DelegationID(validating: "delegation-1"))),
        ])
        let decision = try phase5Decision(rules: [phase5Rule(condition: condition)])
        XCTAssertEqual(decision.outcome, .deny)
        XCTAssertTrue(decision.reasons.contains(.conditionIndeterminate))
    }

    func testRepresentedProvenanceSourceMatches() throws {
        let rule = try phase5Rule(
            condition: .predicate(.provenanceContainsSource(.retrievedWebContent)))
        XCTAssertEqual(try phase5Decision(rules: [rule]).outcome, .allow)
    }

    func testHostVerifiedProvenanceMeansLineageOnly() throws {
        let rule = try phase5Rule(condition: .predicate(.provenanceTrustIsOneOf([.hostVerified])))
        XCTAssertEqual(try phase5Decision(rules: [rule]).outcome, .allow)
    }

    func testSemanticTransformationAbsenceMatchesDefaultFixture() throws {
        let rule = try phase5Rule(
            condition: .predicate(.provenanceContainsNoSemanticTransformation))
        XCTAssertEqual(try phase5Decision(rules: [rule]).outcome, .allow)
    }

    func testExactCompleteInfluenceBoundaryMatches() throws {
        let boundary = try CollectionBoundaryID(validating: "collector-main")
        let rule = try phase5Rule(
            condition: .predicate(.influenceBoundaryCompletenessIs(boundary, .complete)))
        XCTAssertEqual(try phase5Decision(rules: [rule]).outcome, .allow)
    }

    func testInfluenceKindsRemainVisible() throws {
        let toolOutputRule = try phase5Rule(
            condition: .predicate(.influenceContainsNoKind(.toolOutput)))
        let modelOutputRule = try phase5Rule(
            id: "model-rule", condition: .predicate(.influenceContainsNoKind(.modelOutput)))
        XCTAssertEqual(
            try phase5Decision(rules: [toolOutputRule, modelOutputRule]).outcome, .allow)
    }

    func testObligationsAreSortedDeclarationsOnly() throws {
        let rule = try phase5Rule(obligations: [
            .requireAuditEvent, .requireConfirmation, .maximumEvaluationAgeSeconds(60),
        ])
        XCTAssertEqual(
            try phase5Decision(rules: [rule]).obligations,
            [.requireConfirmation, .maximumEvaluationAgeSeconds(60), .requireAuditEvent]
        )
    }
}
