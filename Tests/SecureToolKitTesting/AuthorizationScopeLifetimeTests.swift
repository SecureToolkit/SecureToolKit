import SecureToolKitCore
import XCTest

final class AuthorizationScopeLifetimeTests: XCTestCase {
    func testScopeClaimSortsCapabilitiesDeterministically() throws {
        let claim = try AuthorizationScopeClaim(
            capabilities: [.resourceDelete, .dataRead],
            resources: []
        )
        XCTAssertEqual(claim.capabilities, [.dataRead, .resourceDelete])
    }

    func testScopeClaimSortsResourcesDeterministically() throws {
        let claim = try AuthorizationScopeClaim(
            capabilities: [],
            resources: [ResourceID(rawValue: "z-resource"), ResourceID(rawValue: "a-resource")]
        )
        XCTAssertEqual(claim.resources.map(\.rawValue), ["a-resource", "z-resource"])
    }

    func testScopeClaimRejectsDuplicateCapabilities() {
        assertAuthorizationError(.capabilityMismatch) {
            _ = try AuthorizationScopeClaim(capabilities: [.dataRead, .dataRead], resources: [])
        }
    }

    func testScopeClaimRejectsDuplicateResources() {
        let resource = ResourceID(rawValue: "resource-1")
        assertAuthorizationError(.resourceMismatch) {
            _ = try AuthorizationScopeClaim(capabilities: [], resources: [resource, resource])
        }
    }

    func testScopeClaimRejectsCapabilityCountAboveLimit() {
        assertAuthorizationError(.capabilityMismatch) {
            _ = try AuthorizationScopeClaim(
                capabilities: Array(repeating: .dataRead, count: 17),
                resources: []
            )
        }
    }

    func testScopeClaimRejectsResourceCountAboveLimit() {
        let resources = (0...32).map { ResourceID(rawValue: "resource-\($0)") }
        assertAuthorizationError(.resourceMismatch) {
            _ = try AuthorizationScopeClaim(capabilities: [], resources: resources)
        }
    }

    func testScopeClaimRejectsInvalidResourceSyntax() {
        assertAuthorizationError(.resourceMismatch) {
            _ = try AuthorizationScopeClaim(
                capabilities: [],
                resources: [ResourceID(rawValue: "INVALID")]
            )
        }
    }

    func testIssuerComputesCapabilityIntersection() throws {
        XCTAssertEqual(try Phase6Fixture().authorization().scope.capabilities, [.financialTransfer])
    }

    func testIssuerComputesResourceIntersection() throws {
        XCTAssertEqual(
            try Phase6Fixture().authorization().scope.resources,
            [ResourceID(rawValue: "invoice-1042")]
        )
    }

    func testEffectiveScopeIsDeterministicAcrossIssuance() throws {
        let fixture = try Phase6Fixture()
        let first = try fixture.authorization().scope
        let second = try fixture.authorization().scope
        XCTAssertEqual(first, second)
    }

    func testScopeClaimEqualityIsExact() throws {
        let a = try AuthorizationScopeClaim(capabilities: [.dataRead], resources: [])
        let b = try AuthorizationScopeClaim(capabilities: [.dataWrite], resources: [])
        XCTAssertNotEqual(a, b)
    }

    func testEmptyScopeClaimIsRepresentableButNotAuthority() throws {
        let claim = try AuthorizationScopeClaim(capabilities: [], resources: [])
        XCTAssertTrue(claim.capabilities.isEmpty && claim.resources.isEmpty)
    }

    func testLifetimeRequestAcceptsBoundedDurationInput() throws {
        let request = try AuthorizationLifetimeRequest(
            expiresAt: phase4Time(105),
            maximumLifetimeSeconds: 10
        )
        XCTAssertEqual(request.maximumLifetimeSeconds, 10)
    }

    func testLifetimeRequestRejectsZeroMaximum() throws {
        assertAuthorizationError(.lifetimeLimitExceeded) {
            _ = try AuthorizationLifetimeRequest(
                expiresAt: phase4Time(105),
                maximumLifetimeSeconds: 0
            )
        }
    }

    func testLifetimeRequestRejectsMaximumAboveGlobalLimit() throws {
        assertAuthorizationError(.lifetimeLimitExceeded) {
            _ = try AuthorizationLifetimeRequest(
                expiresAt: phase4Time(105),
                maximumLifetimeSeconds: 3_601
            )
        }
    }

    func testIssuerAcceptsEvaluationTimeAsIssuedAt() throws {
        let fixture = try Phase6Fixture()
        XCTAssertEqual(
            try fixture.authorization().lifetime.issuedAt, fixture.evaluationInput.evaluationTime)
    }

    func testIssuerBindsExclusiveExpiry() throws {
        XCTAssertEqual(
            try Phase6Fixture().authorization(expiresAt: 105).lifetime.expiresAt,
            try phase4Time(105))
    }

    func testIssuerRejectsExpiryAtIssueTime() throws {
        let fixture = try Phase6Fixture()
        assertAuthorizationError(.invalidLifetime) { _ = try fixture.authorization(expiresAt: 100) }
    }

    func testIssuerRejectsExpiryBeforeIssueTime() throws {
        let fixture = try Phase6Fixture()
        assertAuthorizationError(.invalidLifetime) { _ = try fixture.authorization(expiresAt: 99) }
    }

    func testIssuerRejectsDurationAboveRequestedMaximum() throws {
        let fixture = try Phase6Fixture()
        assertAuthorizationError(.lifetimeLimitExceeded) {
            _ = try fixture.authorization(expiresAt: 105, maximumLifetime: 4)
        }
    }

    func testIssuerRejectsExpiryBeyondIntentAndAttestations() throws {
        let fixture = try Phase6Fixture()
        assertAuthorizationError(.invalidLifetime) {
            _ = try fixture.authorization(expiresAt: 111, maximumLifetime: 20)
        }
    }

    func testLifetimeExpectationIsNonAuthoritativeValue() throws {
        let expectation = AuthorizationLifetimeExpectation(
            issuedAt: try phase4Time(100),
            expiresAt: try phase4Time(105),
            maximumLifetimeSeconds: 10
        )
        XCTAssertEqual(expectation.expiresAt, try phase4Time(105))
    }

    func testFreshnessBindsExplicitEvaluationTime() throws {
        let fixture = try Phase6Fixture()
        XCTAssertEqual(
            try fixture.authorization().freshness.evaluationTime,
            fixture.evaluationInput.evaluationTime)
    }

    func testLifetimeNeverExceedsApplicableInputExpiry() throws {
        let authorization = try Phase6Fixture().authorization()
        XCTAssertLessThanOrEqual(
            authorization.lifetime.expiresAt,
            authorization.binding.evaluationInput.intent.validity.expiresAt)
    }
}
