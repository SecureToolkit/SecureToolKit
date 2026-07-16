import SecureToolKitCore
import XCTest

final class AuthorizationContractTests: XCTestCase {
    func testAuthorizationHasValueSemantics() throws {
        let authorization = try Phase6Fixture().authorization()
        let copy = authorization
        XCTAssertEqual(copy, authorization)
    }

    func testAuthorizationInequalityIncludesIdentity() throws {
        let fixture = try Phase6Fixture()
        let first = try fixture.authorization(id: "authorization-1")
        let second = try fixture.authorization(id: "authorization-2")
        XCTAssertNotEqual(first, second)
    }

    func testAuthorizationInequalityIncludesReplayIdentity() throws {
        let fixture = try Phase6Fixture()
        let first = try fixture.authorization(replayID: "replay-1")
        let second = try fixture.authorization(replayID: "replay-2")
        XCTAssertNotEqual(first, second)
    }

    func testAuthorizationInequalityIncludesConsumptionIdentity() throws {
        let fixture = try Phase6Fixture()
        let first = try fixture.authorization(consumptionID: "consumption-1")
        let second = try fixture.authorization(consumptionID: "consumption-2")
        XCTAssertNotEqual(first, second)
    }

    func testReplayScopeBindsAuthorizationIdentity() throws {
        let authorization = try Phase6Fixture().authorization()
        XCTAssertEqual(authorization.replay.scope.authorizationID, authorization.id)
    }

    func testReplayScopeBindsCanonicalRequest() throws {
        let authorization = try Phase6Fixture().authorization()
        XCTAssertEqual(
            authorization.replay.scope.canonicalRequest, authorization.binding.canonicalRequest)
    }

    func testReplayScopeBindsSubjectTenantAndSession() throws {
        let authorization = try Phase6Fixture().authorization()
        XCTAssertEqual(authorization.replay.scope.subjectID, authorization.binding.subjectID)
        XCTAssertEqual(authorization.replay.scope.tenantID, authorization.binding.tenantID)
        XCTAssertEqual(
            authorization.replay.scope.sessionBinding, authorization.binding.sessionBinding)
    }

    func testAuthorizationReferenceCarriesNoFullPolicyOrRequest() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let result = try AuthorizationValidator.validate(
            authorization,
            context: fixture.context(for: authorization),
            evaluationTime: phase4Time(104)
        )
        XCTAssertEqual(result.reference.replayID, authorization.replay.replayID)
    }

    func testAuthorizationErrorContainsOnlyStableTypedFields() {
        do {
            _ = try AuthorizationID(validating: "INVALID")
            XCTFail("Expected rejection")
        } catch let error as AuthorizationError {
            XCTAssertEqual(error.reason, .invalidIdentifier)
            XCTAssertEqual(error.field, .identifier)
            XCTAssertEqual(error.limit, 64)
        } catch {
            XCTFail("Expected AuthorizationError")
        }
    }

    func testAuthorizationErrorDoesNotEchoRejectedIdentifier() {
        do {
            _ = try AuthorizationID(validating: "SECRET_INVALID")
            XCTFail("Expected rejection")
        } catch let error as AuthorizationError {
            XCTAssertFalse(String(describing: error).contains("SECRET_INVALID"))
        } catch {
            XCTFail("Expected AuthorizationError")
        }
    }

    func testAuthorizationTypesAreSendable() throws {
        func requireSendable<T: Sendable>(_: T) {}
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        requireSendable(authorization)
        requireSendable(try fixture.context(for: authorization))
    }

    func testAuthorizationTypesAreHashable() throws {
        let authorization = try Phase6Fixture().authorization()
        XCTAssertEqual(Set([authorization, authorization]).count, 1)
    }
}
