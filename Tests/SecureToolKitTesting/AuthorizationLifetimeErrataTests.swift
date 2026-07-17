import SecureToolKitCore
import XCTest

final class AuthorizationLifetimeErrataTests: XCTestCase {
    func testEqualIssueAndEvaluationTimeValidates() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization(issuedAt: 100)

        XCTAssertNoThrow(
            try phase6Validate(
                authorization,
                context: fixture.context(for: authorization),
                evaluationTime: phase4Time(100)
            )
        )
    }

    func testLaterIssueTimeWithinMaximumAgeValidatesIssuerArtifact() throws {
        let fixture = try freshnessFixture(maximumAge: 5)
        let authorization = try fixture.authorization(expiresAt: 106, issuedAt: 102)

        let result = try phase6Validate(
            authorization,
            context: fixture.context(for: authorization),
            evaluationTime: phase4Time(102)
        )

        XCTAssertEqual(result.reference.authorizationID, authorization.id)
        XCTAssertEqual(result.consumptionBinding, authorization.consumptionBinding)
    }

    func testLaterIssueTimeAtMaximumAgeBoundaryValidates() throws {
        let fixture = try freshnessFixture(maximumAge: 2)
        let authorization = try fixture.authorization(expiresAt: 106, issuedAt: 102)

        XCTAssertNoThrow(
            try phase6Validate(
                authorization,
                context: fixture.context(for: authorization),
                evaluationTime: phase4Time(102)
            )
        )
    }

    func testLaterIssueTimeBeyondMaximumAgeRejectsIssuance() throws {
        let fixture = try freshnessFixture(maximumAge: 2)

        assertAuthorizationError(.evaluationTooOld) {
            _ = try fixture.authorization(expiresAt: 106, issuedAt: 103)
        }
    }

    func testIssueTimeBeforeEvaluationTimeRejectsIssuance() throws {
        let fixture = try Phase6Fixture()

        assertAuthorizationError(.futureAuthorization) {
            _ = try fixture.authorization(expiresAt: 105, issuedAt: 99)
        }
    }

    func testIssuedAtArtifactSubstitutionRejectsExactValidation() throws {
        let fixture = try Phase6Fixture()
        let expected = try fixture.authorization(issuedAt: 100)
        let substituted = try fixture.authorization(issuedAt: 101)

        assertAuthorizationError(.invalidLifetime) {
            _ = try phase6Validate(
                substituted,
                context: fixture.context(for: expected),
                evaluationTime: phase4Time(101)
            )
        }
    }

    func testEvaluationTimeSubstitutionRejectsExactValidation() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let substitutedInput = try fixture.phase4.evaluationInput(
            evaluationTime: phase4Time(101)
        )

        assertAuthorizationError(.evaluationMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(
                    for: authorization,
                    evaluationInput: substitutedInput
                ),
                evaluationTime: phase4Time(101)
            )
        }
    }

    func testFreshnessObligationRemovalOrMutationRejectsExactValidation() throws {
        let original = try freshnessFixture(maximumAge: 2)
        let authorization = try original.authorization(expiresAt: 106, issuedAt: 102)
        let removed = try Phase6Fixture()
        let mutated = try freshnessFixture(maximumAge: 3)

        for replacement in [removed, mutated] {
            assertAuthorizationError(.policyMismatch) {
                _ = try phase6Validate(
                    authorization,
                    context: original.context(
                        for: authorization,
                        policyDecision: replacement.decision,
                        policySnapshot: replacement.policySnapshot
                    ),
                    evaluationTime: phase4Time(102)
                )
            }
        }
    }

    func testIssueBoundaryIsInclusiveAndExpiryBoundaryIsExclusive() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization(expiresAt: 105, issuedAt: 101)
        let context = try fixture.context(for: authorization)

        XCTAssertNoThrow(
            try phase6Validate(
                authorization,
                context: context,
                evaluationTime: phase4Time(101)
            )
        )
        assertAuthorizationError(.expiredAuthorization) {
            _ = try phase6Validate(
                authorization,
                context: context,
                evaluationTime: phase4Time(105)
            )
        }
    }

    func testLaterIssueTimeValidationIsDeterministicAndNonConsuming() throws {
        let fixture = try freshnessFixture(maximumAge: 2)
        let authorization = try fixture.authorization(expiresAt: 106, issuedAt: 102)
        let context = try fixture.context(for: authorization)

        let first = try phase6Validate(
            authorization,
            context: context,
            evaluationTime: phase4Time(103)
        )
        let second = try phase6Validate(
            authorization,
            context: context,
            evaluationTime: phase4Time(103)
        )

        XCTAssertEqual(first, second)
    }

    private func freshnessFixture(maximumAge: UInt64) throws -> Phase6Fixture {
        try Phase6Fixture(
            rules: [
                phase5Rule(obligations: [.maximumEvaluationAgeSeconds(maximumAge)])
            ]
        )
    }
}
