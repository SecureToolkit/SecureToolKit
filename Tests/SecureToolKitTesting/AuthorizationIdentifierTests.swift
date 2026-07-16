import SecureToolKitCore
import XCTest

final class AuthorizationIdentifierTests: XCTestCase {
    func testAuthorizationIdentifierAcceptsLowercaseASCII() throws {
        XCTAssertEqual(
            try AuthorizationID(validating: "authorization-1").rawValue, "authorization-1")
    }

    func testReplayIdentifierAcceptsLowercaseASCII() throws {
        XCTAssertEqual(try AuthorizationReplayID(validating: "replay-1").rawValue, "replay-1")
    }

    func testConsumptionIdentifierAcceptsLowercaseASCII() throws {
        XCTAssertEqual(
            try AuthorizationConsumptionID(validating: "consume-1").rawValue, "consume-1")
    }

    func testAuthorizationIdentifierRejectsEmpty() {
        assertAuthorizationError(.invalidIdentifier) { _ = try AuthorizationID(validating: "") }
    }

    func testAuthorizationIdentifierRejectsUppercase() {
        assertAuthorizationError(.invalidIdentifier) {
            _ = try AuthorizationID(validating: "Authorization")
        }
    }

    func testAuthorizationIdentifierRejectsUnderscore() {
        assertAuthorizationError(.invalidIdentifier) {
            _ = try AuthorizationID(validating: "authorization_1")
        }
    }

    func testAuthorizationIdentifierRejectsLeadingHyphen() {
        assertAuthorizationError(.invalidIdentifier) {
            _ = try AuthorizationID(validating: "-authorization")
        }
    }

    func testAuthorizationIdentifierRejectsTrailingHyphen() {
        assertAuthorizationError(.invalidIdentifier) {
            _ = try AuthorizationID(validating: "authorization-")
        }
    }

    func testAuthorizationIdentifierRejectsNonASCII() {
        assertAuthorizationError(.invalidIdentifier) {
            _ = try AuthorizationID(validating: "authorizatiön")
        }
    }

    func testAuthorizationIdentifierRejectsOverlongValue() {
        assertAuthorizationError(.invalidIdentifier) {
            _ = try AuthorizationID(validating: String(repeating: "a", count: 65))
        }
    }

    func testReplayIdentifierUsesSpecificFailure() {
        assertAuthorizationError(.invalidReplayIdentity) {
            _ = try AuthorizationReplayID(validating: "BAD")
        }
    }

    func testConsumptionIdentifierUsesSpecificFailure() {
        assertAuthorizationError(.invalidConsumptionIdentity) {
            _ = try AuthorizationConsumptionID(validating: "BAD")
        }
    }

    func testIdentifiersAcceptMaximumLength() throws {
        XCTAssertEqual(
            try AuthorizationID(validating: String(repeating: "a", count: 64)).rawValue.utf8.count,
            64
        )
    }

    func testAuthorizationIdentifiersOrderDeterministically() throws {
        let values = try [AuthorizationID(validating: "b"), AuthorizationID(validating: "a")]
        XCTAssertEqual(values.sorted().map(\.rawValue), ["a", "b"])
    }

    func testReplayIdentifiersOrderDeterministically() throws {
        let values = try [
            AuthorizationReplayID(validating: "b"), AuthorizationReplayID(validating: "a"),
        ]
        XCTAssertEqual(values.sorted().map(\.rawValue), ["a", "b"])
    }

    func testConsumptionIdentifiersOrderDeterministically() throws {
        let values = try [
            AuthorizationConsumptionID(validating: "b"),
            AuthorizationConsumptionID(validating: "a"),
        ]
        XCTAssertEqual(values.sorted().map(\.rawValue), ["a", "b"])
    }

    func testVersionOneHasStableGeneration() {
        XCTAssertEqual(AuthorizationVersion.v1.generation, 1)
    }

    func testVersionValidationAcceptsOne() throws {
        XCTAssertEqual(try AuthorizationVersion(validating: 1), .v1)
    }

    func testVersionValidationRejectsUnknownGeneration() {
        assertAuthorizationError(.unsupportedVersion) {
            _ = try AuthorizationVersion(validating: 2)
        }
    }

    func testAuthorizationGenerationRejectsZero() {
        assertAuthorizationError(.generationMismatch) { _ = try AuthorizationGeneration(0) }
    }

    func testAuthorizationGenerationOrdersNumerically() throws {
        XCTAssertLessThan(try AuthorizationGeneration(1), try AuthorizationGeneration(2))
    }

    func testAuthorizationLimitsAreStable() {
        XCTAssertEqual(AuthorizationLimits.maximumIdentifierLength, 64)
        XCTAssertEqual(AuthorizationLimits.maximumLifetimeSeconds, 3_600)
        XCTAssertEqual(AuthorizationLimits.maximumCapabilities, 16)
        XCTAssertEqual(AuthorizationLimits.maximumResources, 32)
    }
}
