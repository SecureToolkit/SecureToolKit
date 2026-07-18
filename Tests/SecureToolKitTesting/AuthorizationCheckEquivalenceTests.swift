import SecureToolKitCore
import XCTest

final class AuthorizationCheckEquivalenceTests: XCTestCase {
    func testIssuanceFirstFailureRemainsHostBoundaryBeforeDecisionOutcome() throws {
        let fixture = try Phase6Fixture(rules: [phase5Rule(effect: .deny)])

        assertExactAuthorizationError(.hostAuthorityMismatch, field: .hostAuthority) {
            _ = try fixture.authorization(
                hostCapabilityBoundary: HostCapabilityBoundary()
            )
        }
    }

    func testValidationFirstFailureOrderingRemainsExact() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let otherPolicy = try Phase6Fixture(rules: [phase5Rule(id: "other-rule")])
        let otherInput = try Phase6Fixture(session: .sessionIndependent)
        let context = try fixture.context(
            for: authorization,
            policyDecision: otherPolicy.decision,
            evaluationInput: otherInput.evaluationInput
        )

        assertExactAuthorizationError(.policyMismatch, field: .policy) {
            _ = try phase6Validate(
                authorization,
                context: context,
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testIssueAndValidationTimeBoundariesRemainExact() throws {
        let fixture = try Phase6Fixture()

        assertExactAuthorizationError(.futureAuthorization, field: .lifetime) {
            _ = try fixture.authorization(issuedAt: 99)
        }

        let authorization = try fixture.authorization(expiresAt: 105, issuedAt: 100)
        let context = try fixture.context(for: authorization)
        XCTAssertNoThrow(
            try phase6Validate(
                authorization,
                context: context,
                evaluationTime: phase4Time(100)
            )
        )
        assertExactAuthorizationError(.futureAuthorization, field: .lifetime) {
            _ = try phase6Validate(
                authorization,
                context: context,
                evaluationTime: phase4Time(99)
            )
        }
        assertExactAuthorizationError(.expiredAuthorization, field: .lifetime) {
            _ = try phase6Validate(
                authorization,
                context: context,
                evaluationTime: phase4Time(105)
            )
        }
    }

    func testSameIdentityPolicySnapshotSubstitutionRemainsRejected() throws {
        let fixture = try Phase6Fixture()
        let substituted = try phase5Snapshot(policies: [
            phase5Policy(rules: [phase5Rule(id: "substituted-rule")])
        ])

        XCTAssertEqual(substituted.id, fixture.policySnapshot.id)
        XCTAssertEqual(substituted.version, fixture.policySnapshot.version)
        XCTAssertNotEqual(substituted, fixture.policySnapshot)
        assertExactAuthorizationError(.policyMismatch, field: .policy) {
            _ = try fixture.authorization(policySnapshot: substituted)
        }
    }

    func testSameIdentityToolSnapshotSubstitutionRemainsRejected() throws {
        let fixture = try Phase6Fixture()
        let substitutedDefinition = try makeDefinition(title: "Substituted title")
        let substituted = try makeInitialSnapshot(definitions: [substitutedDefinition])

        XCTAssertEqual(substituted.id, fixture.registrySnapshot.id)
        XCTAssertEqual(substituted.version, fixture.registrySnapshot.version)
        XCTAssertNotEqual(substituted, fixture.registrySnapshot)
        assertExactAuthorizationError(.toolMismatch, field: .tool) {
            _ = try fixture.authorization(registrySnapshot: substituted)
        }
    }

    func testValidationRejectsNarrowedAndBroadenedScopeExpectations() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let narrowed = try AuthorizationScopeClaim(
            capabilities: [],
            resources: authorization.scope.resources
        )
        let broadened = try AuthorizationScopeClaim(
            capabilities: authorization.scope.capabilities + [.dataRead],
            resources: authorization.scope.resources
        )

        for scope in [narrowed, broadened] {
            assertExactAuthorizationError(.capabilityMismatch, field: .capabilities) {
                _ = try phase6Validate(
                    authorization,
                    context: fixture.context(for: authorization, scope: scope),
                    evaluationTime: phase4Time(104)
                )
            }
        }
    }

    func testParallelHostBoundaryRemainsRejectedByIssuerAndValidator() throws {
        let fixture = try Phase6Fixture()
        let parallelBoundary = HostCapabilityBoundary()

        assertExactAuthorizationError(.hostAuthorityMismatch, field: .hostAuthority) {
            _ = try fixture.authorization(hostCapabilityBoundary: parallelBoundary)
        }

        let authorization = try fixture.authorization()
        assertExactAuthorizationError(.hostAuthorityMismatch, field: .hostAuthority) {
            _ = try phase6Validate(
                authorization,
                hostCapabilityBoundary: parallelBoundary,
                context: fixture.context(for: authorization),
                evaluationTime: phase4Time(104)
            )
        }
    }

    private func assertExactAuthorizationError(
        _ reason: AuthorizationFailureReason,
        field: AuthorizationField,
        limit: UInt64? = nil,
        file: StaticString = #filePath,
        line: UInt = #line,
        _ operation: () throws -> Void
    ) {
        XCTAssertThrowsError(try operation(), file: file, line: line) { error in
            guard let authorizationError = error as? AuthorizationError else {
                return XCTFail("Expected AuthorizationError", file: file, line: line)
            }
            XCTAssertEqual(authorizationError.reason, reason, file: file, line: line)
            XCTAssertEqual(authorizationError.field, field, file: file, line: line)
            XCTAssertEqual(authorizationError.limit, limit, file: file, line: line)
        }
    }
}
