import SecureToolKitCore
import XCTest

final class Phase7ConformanceTests: XCTestCase {
    func `testCompleteLifecycleConforms`() throws {
        XCTAssertTrue(try verifyConformance(makeValidationFixture()).isConforming)
    }

    func `testLifecycleOrderingHasNoSkippedStage`() throws {
        let lifecycle = try verifyConformance(makeValidationFixture()).lifecycle
        XCTAssertTrue(lifecycle.hasEveryCompletedStage)
        XCTAssertTrue(lifecycle.hasExactForwardDependencies)
    }

    func `testDependencyGraphIsAcyclic`() throws {
        XCTAssertTrue(try verifyConformance(makeValidationFixture()).lifecycle.isAcyclic)
    }

    func `testControlledConstructorReachabilityRemainsClosed`() throws {
        XCTAssertTrue(
            try verifyConformance(makeValidationFixture()).lifecycle.hasControlledConstruction)
    }

    func `testRepresentationAndSemanticVersionsAreExact`() throws {
        XCTAssertTrue(try verifyConformance(makeValidationFixture()).versionsAreExact)
    }

    func `testCanonicalizationV1Parity`() throws {
        let fixture = try makeValidationFixture()
        XCTAssertTrue(verifyConformance(fixture).canonicalizationIsV1)
        XCTAssertEqual(
            fixture.issuance.authorization.binding.canonicalRequest.canonicalizationVersion, .v1)
    }

    func `testCanonicalBytesAreStableAndUnaffected`() throws {
        let request = try makeValidationFixture().issuance.authorization.binding.canonicalRequest
        XCTAssertEqual(request.canonicalBytes(), request.canonicalBytes())
    }

    func `testIndependentFinalBindingIsExact`() throws {
        XCTAssertTrue(try verifyConformance(makeValidationFixture()).independentBindingsAreExact)
    }

    func `testSubstitutedFinalBindingFailsConformance`() throws {
        let exact = try makeValidationFixture()
        let other = try makeValidationFixture(
            challengeID: "other-challenge", confirmationID: "other-confirmation")
        let result = verifyConformance(
            exact, finalConsumptionBinding: other.output.consumptionBinding)
        XCTAssertFalse(result.isConforming)
    }

    func `testPhase6AndPhase7RemainNominallySeparated`() throws {
        let phase6 = try Phase6Fixture().authorization()
        let phase7 = try makeValidationFixture().issuance.authorization
        XCTAssertNotEqual(
            String(reflecting: type(of: phase6)), String(reflecting: type(of: phase7)))
    }

    func `testFieldInventoriesAreExact`() throws {
        let result = try verifyConformance(makeValidationFixture())
        XCTAssertEqual(
            Set(Mirror(reflecting: result).children.compactMap(\.label)),
            [
                "lifecycle", "versionsAreExact", "canonicalizationIsV1",
                "independentBindingsAreExact", "isConforming",
            ])
        XCTAssertEqual(
            Set(Mirror(reflecting: result.lifecycle).children.compactMap(\.label)),
            [
                "hasEveryCompletedStage", "hasExactForwardDependencies", "isAcyclic",
                "hasControlledConstruction",
            ])
    }

    func `testValuesAreImmutableSendableAndHashable`() throws {
        func requireSendable<T: Sendable>(_: T) {}
        func requireHashable<T: Hashable>(_: T) {}
        let result = try verifyConformance(makeValidationFixture())
        requireSendable(result)
        requireHashable(result)
        requireSendable(result.lifecycle)
        requireHashable(result.lifecycle)
    }

    func `testRepeatedVerificationIsDeterministic`() throws {
        let fixture = try makeValidationFixture()
        let expected = verifyConformance(fixture)
        for _ in 0..<100 {
            XCTAssertEqual(verifyConformance(fixture), expected)
        }
    }

    func `testConcurrentVerificationIsDeterministic`() async throws {
        let fixture = try makeValidationFixture()
        let expected = verifyConformance(fixture)
        let results = await withTaskGroup(of: Phase7ConformanceResult.self) { group in
            for _ in 0..<100 { group.addTask { verifyConformance(fixture) } }
            var values: [Phase7ConformanceResult] = []
            for await value in group { values.append(value) }
            return values
        }
        XCTAssertEqual(results.count, 100)
        XCTAssertTrue(results.allSatisfy { $0 == expected })
    }

    func `testNoHiddenAuthorityOrHostValidationResult`() throws {
        let labels = Set(
            Mirror(reflecting: try verifyConformance(makeValidationFixture())).children.compactMap(
                \.label))
        XCTAssertTrue(
            labels.isDisjoint(with: [
                "authorization", "hostCapabilityBoundary", "execute", "consume", "reservation",
            ]))
    }

    func `testNoAmbientClockPersistenceNetworkingOrOrderingState`() throws {
        let first = try verifyConformance(makeValidationFixture())
        let second = try verifyConformance(makeValidationFixture())
        XCTAssertEqual(first, second)
    }

    func `testPrivacySafeResultContainsNoPayloadOrDiagnostic`() throws {
        let result = try verifyConformance(makeValidationFixture())
        let labels = Set(Mirror(reflecting: result).children.compactMap(\.label))
        XCTAssertTrue(
            labels.isDisjoint(with: [
                "prompt", "document", "arguments", "credential", "secret", "message", "failure",
            ]))
    }

    func `testPublicVerificationAPIIsAdditiveAndNonAuthoritative`() throws {
        XCTAssertTrue(try verifyConformance(makeValidationFixture()).isConforming)
        XCTAssertNotEqual(
            String(reflecting: Phase7ConformanceResult.self),
            String(reflecting: Phase7AuthorizationValidationResult.self)
        )
    }
}

private func makeValidationFixture(
    challengeID: String = "phase7-challenge-1",
    confirmationID: String = "phase7-confirmation-1"
) throws -> Phase7AuthorizationValidationFixture {
    try Phase7AuthorizationValidationFixture(
        challengeID: challengeID, confirmationID: confirmationID)
}

private func verifyConformance(
    _ fixture: Phase7AuthorizationValidationFixture,
    finalConsumptionBinding: Phase7AuthorizationConsumptionBinding? = nil
) -> Phase7ConformanceResult {
    let confirmed = fixture.issuance.authorizationFixture
    let validationFixture = confirmed.validation
    let artifactFixture = validationFixture.artifactFixture
    let challenge = artifactFixture.authorityFixture.challenge
    return Phase7ConformanceValidator.verify(
        requirement: confirmed.eligibility.requirement,
        prospectiveAuthorization: confirmed.eligibility.prospectiveAuthorization,
        presentationFacts: challenge.binding.presentationFacts,
        challenge: challenge,
        presentationEvidence: artifactFixture.authorityFixture.presentationEvidence,
        confirmationAuthorityEvidence: artifactFixture.authorityEvidence,
        artifact: validationFixture.artifact,
        eligibility: confirmed.eligibility,
        authorization: fixture.issuance.authorization,
        finalConsumptionBinding: finalConsumptionBinding ?? fixture.output.consumptionBinding,
        issuanceOutput: fixture.output,
        authorizationValidation: fixture.validate()
    )
}
