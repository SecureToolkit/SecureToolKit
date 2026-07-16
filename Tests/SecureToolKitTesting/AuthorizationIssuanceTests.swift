import SecureToolKitCore
import XCTest

final class AuthorizationIssuanceTests: XCTestCase {
    func testIssuerRejectsDifferentHostCapabilityBoundary() throws {
        let fixture = try Phase6Fixture()
        assertAuthorizationError(.hostAuthorityMismatch) {
            _ = try fixture.authorization(
                hostCapabilityBoundary: HostCapabilityBoundary()
            )
        }
    }

    func testAllowDecisionCanBeIssuedOnlyThroughIssuer() throws {
        XCTAssertEqual(try Phase6Fixture().authorization().binding.policyDecision.outcome, .allow)
    }

    func testAllowDecisionIsNotAuthorization() throws {
        let fixture = try Phase6Fixture()
        XCTAssertNotEqual(
            String(describing: type(of: fixture.decision)), String(describing: Authorization.self))
    }

    func testIssuerBindsCallerAuthorizationIdentity() throws {
        XCTAssertEqual(
            try Phase6Fixture().authorization(id: "authorization-7").id.rawValue, "authorization-7")
    }

    func testIssuerBindsVersionOne() throws {
        XCTAssertEqual(try Phase6Fixture().authorization().version, .v1)
    }

    func testIssuerBindsRenewalGeneration() throws {
        let authorization = try Phase6Fixture().authorization()
        XCTAssertEqual(
            authorization.generation.generation,
            authorization.freshness.renewalGeneration.generation)
    }

    func testIssuerBindsExactPolicyDecision() throws {
        let fixture = try Phase6Fixture()
        XCTAssertEqual(try fixture.authorization().binding.policyDecision, fixture.decision)
    }

    func testIssuerBindsExactEvaluationInput() throws {
        let fixture = try Phase6Fixture()
        XCTAssertEqual(try fixture.authorization().binding.evaluationInput, fixture.evaluationInput)
    }

    func testIssuerBindsExactCanonicalRequest() throws {
        let fixture = try Phase6Fixture()
        XCTAssertEqual(
            try fixture.authorization().binding.canonicalRequest,
            fixture.evaluationInput.canonicalRequest)
    }

    func testIssuerBindsExactToolDefinition() throws {
        let fixture = try Phase6Fixture()
        XCTAssertEqual(
            try fixture.authorization().binding.toolDefinition, fixture.phase4.lookup.definition)
        XCTAssertEqual(
            try fixture.authorization().binding.hostAuthority,
            fixture.evaluationInput.hostAuthority
        )
        let authorization = try fixture.authorization()
        XCTAssertTrue(
            authorization.scope.capabilities.allSatisfy(
                authorization.binding.hostAuthority.scope.capabilities.contains
            )
        )
        XCTAssertTrue(
            authorization.scope.resources.allSatisfy(
                authorization.binding.hostAuthority.scope.resources.contains
            )
        )
    }

    func testIssuerBindsExactRegistrySnapshot() throws {
        let fixture = try Phase6Fixture()
        XCTAssertEqual(
            try fixture.authorization().binding.registrySnapshot, fixture.registrySnapshot)
    }

    func testIssuerBindsExactPolicySnapshot() throws {
        let fixture = try Phase6Fixture()
        XCTAssertEqual(try fixture.authorization().binding.policySnapshot, fixture.policySnapshot)
    }

    func testIssuerRejectsDenyDecision() throws {
        let fixture = try Phase6Fixture(rules: [phase5Rule(effect: .deny)])
        assertAuthorizationError(.decisionNotAllowed) { _ = try fixture.authorization() }
    }

    func testIssuerRejectsConfirmationDecision() throws {
        let fixture = try Phase6Fixture(rules: [phase5Rule(effect: .requireConfirmation)])
        assertAuthorizationError(.confirmationRequired) { _ = try fixture.authorization() }
    }

    func testIssuerRejectsConfirmationObligation() throws {
        let fixture = try Phase6Fixture(rules: [
            phase5Rule(obligations: [.requireConfirmation])
        ])
        assertAuthorizationError(.confirmationRequired) { _ = try fixture.authorization() }
    }

    func testIssuerRejectsAuditObligationBecausePhaseSixCannotSatisfyIt() throws {
        let fixture = try Phase6Fixture(rules: [
            phase5Rule(obligations: [.requireAuditEvent])
        ])
        assertAuthorizationError(.obligationUnsatisfied) { _ = try fixture.authorization() }
    }

    func testIssuerAcceptsFreshEvaluationObligationStructurally() throws {
        let fixture = try Phase6Fixture(rules: [
            phase5Rule(obligations: [.maximumEvaluationAgeSeconds(60)])
        ])
        XCTAssertEqual(
            try fixture.authorization().freshness.evaluationTime,
            fixture.evaluationInput.evaluationTime)
    }

    func testIssuerAcceptsSingleUseObligationByContract() throws {
        let fixture = try Phase6Fixture(rules: [
            phase5Rule(obligations: [.requireSingleUseAuthorization])
        ])
        XCTAssertEqual(
            try fixture.authorization().replay.consumptionContract, .atomicSingleUseRequired)
    }

    func testIssuerAcceptsCompleteInfluenceBoundaryObligation() throws {
        let boundary = try CollectionBoundaryID(validating: "collector-main")
        let fixture = try Phase6Fixture(rules: [
            phase5Rule(obligations: [.requireCompleteInfluenceBoundary(boundary)])
        ])
        XCTAssertEqual(try fixture.authorization().binding.policyDecision.outcome, .allow)
    }

    func testIssuerRejectsUnknownInfluenceBoundaryObligation() throws {
        let boundary = try CollectionBoundaryID(validating: "missing-boundary")
        let fixture = try Phase6Fixture(rules: [
            phase5Rule(obligations: [.requireCompleteInfluenceBoundary(boundary)])
        ])
        assertAuthorizationError(.obligationUnsatisfied) { _ = try fixture.authorization() }
    }

    func testIssuerRejectsDifferentEvaluationInput() throws {
        let fixture = try Phase6Fixture()
        let other = try Phase6Fixture(session: .sessionIndependent)
        assertAuthorizationError(.evaluationMismatch) {
            _ = try fixture.authorization(evaluationInput: other.evaluationInput)
        }
    }

    func testIssuerRejectsSameIdentityPolicySnapshotWithDifferentContent() throws {
        let fixture = try Phase6Fixture()
        let other = try phase5Snapshot(policies: [
            phase5Policy(rules: [phase5Rule(id: "substituted-rule")])
        ])
        XCTAssertEqual(other.id, fixture.policySnapshot.id)
        XCTAssertEqual(other.version, fixture.policySnapshot.version)
        XCTAssertNotEqual(other, fixture.policySnapshot)
        assertAuthorizationError(.policyMismatch) {
            _ = try fixture.authorization(policySnapshot: other)
        }
        let parallelBoundary = try phase5Snapshot(
            policies: [phase5Policy()],
            capabilityBoundary: HostCapabilityBoundary()
        )
        XCTAssertEqual(parallelBoundary.id, fixture.policySnapshot.id)
        XCTAssertEqual(parallelBoundary.version, fixture.policySnapshot.version)
        assertAuthorizationError(.hostAuthorityMismatch) {
            _ = try fixture.authorization(policySnapshot: parallelBoundary)
        }
    }

    func testIssuerRejectsDifferentRegistrySnapshot() throws {
        let fixture = try Phase6Fixture()
        let other = try makeInitialSnapshot(
            definitions: [fixture.phase4.lookup.definition],
            snapshotID: "other-registry"
        )
        assertAuthorizationError(.registryMismatch) {
            _ = try fixture.authorization(registrySnapshot: other)
        }
    }
}
