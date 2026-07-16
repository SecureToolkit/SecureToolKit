import SecureToolKitCore
import XCTest

final class PolicyPredicateTests: XCTestCase {
    private func outcome(_ predicate: PolicyPredicate) throws -> PolicyOutcome {
        try phase5Decision(rules: [phase5Rule(condition: .predicate(predicate))]).outcome
    }

    func testExactToolIDMatches() throws {
        let fixture = try Phase4Fixture()
        XCTAssertEqual(try outcome(.exactToolID(fixture.lookup.definition.toolID)), .allow)
    }

    func testToolVersionMismatchDenies() throws {
        XCTAssertEqual(try outcome(.exactToolVersion(ToolVersion(generation: 99))), .deny)
    }

    func testDefinitionMismatchDenies() throws {
        XCTAssertEqual(
            try outcome(.exactDefinitionID(ToolDefinitionID(validating: "other-definition"))), .deny
        )
    }

    func testLifecyclePredicateMatches() throws {
        XCTAssertEqual(try outcome(.lifecycleIs(.active)), .allow)
    }

    func testRiskPredicateMatches() throws {
        let fixture = try Phase4Fixture()
        XCTAssertEqual(
            try outcome(.riskIs(fixture.lookup.definition.metadata.security.risk)), .allow)
    }

    func testSideEffectPredicateMatches() throws {
        let fixture = try Phase4Fixture()
        XCTAssertEqual(
            try outcome(.sideEffectIs(fixture.lookup.definition.metadata.security.sideEffect)),
            .allow)
    }

    func testReversibilityPredicateMatches() throws {
        let fixture = try Phase4Fixture()
        XCTAssertEqual(
            try outcome(
                .reversibilityIs(fixture.lookup.definition.metadata.security.reversibility)), .allow
        )
    }

    func testExactSubjectMatches() throws {
        XCTAssertEqual(try outcome(.exactSubject(phase4Subject)), .allow)
    }

    func testSubjectMismatchDenies() throws {
        XCTAssertEqual(try outcome(.exactSubject(SubjectID(rawValue: "other-subject"))), .deny)
    }

    func testExactTenantMatches() throws {
        XCTAssertEqual(try outcome(.exactTenant(phase4Tenant)), .allow)
    }

    func testTenantMismatchDenies() throws {
        XCTAssertEqual(try outcome(.exactTenant(TenantID(rawValue: "other-tenant"))), .deny)
    }

    func testExactSessionMatches() throws {
        XCTAssertEqual(try outcome(.exactSession(phase4Session)), .allow)
    }

    func testMissingDelegationIsIndeterminateAndDenies() throws {
        let decision = try phase5Decision(rules: [
            phase5Rule(
                condition: .predicate(.exactDelegationID(DelegationID(validating: "delegation-1"))))
        ])
        XCTAssertEqual(decision.outcome, .deny)
        XCTAssertTrue(decision.reasons.contains(.conditionIndeterminate))
    }

    func testAssuranceUsesExactSetMembership() throws {
        XCTAssertEqual(try outcome(.assuranceIsOneOf([.multiFactor, .hardwareBound])), .allow)
        XCTAssertEqual(try outcome(.assuranceIsOneOf([.hardwareBound])), .deny)
    }

    func testAuthenticationMethodIncludesExactCategory() throws {
        XCTAssertEqual(try outcome(.authenticationMethodIncludes(.knowledgeFactor)), .allow)
    }

    func testAuthenticationMethodsIncludeAll() throws {
        XCTAssertEqual(
            try outcome(.authenticationMethodsIncludeAll([.knowledgeFactor, .possessionFactor])),
            .allow
        )
    }

    func testRequestedCapabilitySubsetMatches() throws {
        XCTAssertEqual(try outcome(.requestedCapabilitiesSubsetOf([.financialTransfer])), .allow)
    }

    func testRequestedCapabilityExcessDenies() throws {
        let rule = try phase5Rule(
            constraints: PolicyScopeConstraint(
                capabilities: [.dataRead],
                resources: [ResourceID(rawValue: "invoice-1042")]
            ))
        let decision = try phase5Decision(rules: [rule])
        XCTAssertEqual(decision.outcome, .deny)
        XCTAssertTrue(decision.reasons.contains(.capabilityNotPermitted))
    }

    func testExactRequestedResourceMatches() throws {
        XCTAssertEqual(
            try outcome(.exactRequestedResource(ResourceID(rawValue: "invoice-1042"))), .allow)
    }

    func testResourceExcessDenies() throws {
        let rule = try phase5Rule(
            constraints: PolicyScopeConstraint(
                capabilities: [.financialTransfer],
                resources: []
            ))
        XCTAssertTrue(try phase5Decision(rules: [rule]).reasons.contains(.resourceNotPermitted))
    }

    func testEveryCollectionPredicateRejectsAnEmptyOperand() throws {
        let predicates: [(PolicyPredicate, PolicyPublicationFailure)] = [
            (.assuranceIsOneOf([]), .emptyPredicateOperand),
            (.authenticationMethodsIncludeAll([]), .emptyPredicateOperand),
            (.requestedCapabilitiesSubsetOf([]), .emptyPredicateOperand),
            (.requestedCapabilitiesInclude([]), .emptyPredicateOperand),
            (.intendedCapabilitiesInclude([]), .emptyPredicateOperand),
            (.requestedResourcesSubsetOf([]), .emptyPredicateOperand),
            (.requestedResourcesInclude([]), .emptyPredicateOperand),
            (.provenanceTrustIsOneOf([]), .emptyPredicateOperand),
        ]
        for (predicate, reason) in predicates {
            assertPolicyPublicationError(reason) {
                _ = try phase5Rule(condition: .predicate(predicate))
            }
        }
    }
}
