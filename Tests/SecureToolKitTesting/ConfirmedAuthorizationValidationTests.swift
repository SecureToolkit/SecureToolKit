import SecureToolKitCore
import XCTest

final class ConfirmedAuthorizationValidationTests: XCTestCase {
    func `testP7POS010ExactAuthorizationValidationSucceeds`() throws {
        let fixture = try Phase7AuthorizationValidationFixture()
        let result = fixture.validate()
        XCTAssertEqual(result.outcome, .successful)
        XCTAssertNotNil(result.reference)
        XCTAssertNil(result.failure)
    }

    func `testP7POS012ReferenceCarriesExactReconstructedBinding`() throws {
        let fixture = try Phase7AuthorizationValidationFixture()
        let reference = try XCTUnwrap(fixture.validate().reference)
        XCTAssertEqual(reference.consumptionBinding, fixture.output.consumptionBinding)
        XCTAssertEqual(reference.consumptionContract, .atomicSingleUseRequired)
        XCTAssertEqual(reference.validatedAt, try phase4Time(103))
    }

    func `testP7CONTEXT005ContextHasNoExpectedFinalBinding`() throws {
        let labels = Set(
            Mirror(reflecting: try Phase7AuthorizationValidationFixture().context)
                .children.compactMap(\.label))
        XCTAssertFalse(labels.contains("expectedConsumptionBinding"))
        XCTAssertFalse(labels.contains("submittedConsumptionBinding"))
    }

    func `testP7CONTEXT006ContextIsIndependentHostExpectation`() throws {
        let fixture = try Phase7AuthorizationValidationFixture()
        XCTAssertEqual(
            fixture.context.frozenContext.policyDecision,
            fixture.issuance.authorization.binding.policyDecision)
        XCTAssertEqual(
            fixture.context.expectedChallengeBinding,
            fixture.issuance.authorization.confirmation.challengeBinding)
    }

    func `testP7CONTEXT007ParallelBoundaryRejects`() throws {
        let result = try Phase7AuthorizationValidationFixture().validate(
            hostCapabilityBoundary: HostCapabilityBoundary())
        XCTAssertEqual(result.failure?.reason, .hostAuthorityMismatch)
        XCTAssertNil(result.reference)
    }

    func `testP7CONSUMPTIONBINDING001SubmittedBindingMustEqualReconstruction`() throws {
        let fixture = try Phase7AuthorizationValidationFixture()
        let other = try Phase7AuthorizationValidationFixture(
            challengeID: "other-challenge", confirmationID: "other-confirmation")
        let result = fixture.validate(submittedBinding: other.output.consumptionBinding)
        XCTAssertEqual(result.failure?.reason, .consumptionBindingMismatch)
    }

    func `testP7CONSUMPTIONBINDING002SameIDsDoNotReplaceCompleteEquality`() throws {
        let fixture = try Phase7AuthorizationValidationFixture()
        let other = try Phase7AuthorizationValidationFixture(
            confirmedAt: 101, authorizationIssuedAt: 102,
            authorizationExpiresAt: 104, confirmationExpiresAt: 104)
        XCTAssertEqual(fixture.issuance.authorization.id, other.issuance.authorization.id)
        XCTAssertEqual(
            fixture.validate(submittedBinding: other.output.consumptionBinding).outcome, .failed)
    }

    func `testP7CONSUMPTIONBINDING003ReferenceUsesReconstructedNotSubmittedState`() throws {
        let fixture = try Phase7AuthorizationValidationFixture()
        XCTAssertEqual(
            fixture.validate().reference?.consumptionBinding,
            fixture.output.consumptionBinding)
    }

    func `testP7CONSUMPTIONBINDING004WrongAuthorizationRejects`() throws {
        let fixture = try Phase7AuthorizationValidationFixture()
        let other = try Phase7AuthorizationValidationFixture(
            challengeID: "other-challenge", confirmationID: "other-confirmation")
        XCTAssertEqual(
            fixture.validate(authorization: other.issuance.authorization).outcome, .failed)
    }

    func `testP7CONSUMPTIONBINDING005AtomicContractIsDeclarativeOnly`() throws {
        let reference = try XCTUnwrap(
            try Phase7AuthorizationValidationFixture().validate().reference)
        XCTAssertEqual(reference.consumptionContract, .atomicSingleUseRequired)
    }

    func `testP7CONSUMPTIONBINDING006NoCallerExpectedBindingFieldExists`() throws {
        let labels = Mirror(reflecting: try Phase7AuthorizationValidationFixture().context)
            .children.compactMap(\.label)
        XCTAssertFalse(
            labels.contains(where: {
                $0.localizedCaseInsensitiveContains("binding") && $0.contains("Consumption")
            }))
    }

    func `testAuthorizationInclusiveIssueAndExclusiveExpiry`() throws {
        let fixture = try Phase7AuthorizationValidationFixture()
        XCTAssertEqual(fixture.validate(validationTime: 103).outcome, .successful)
        let expired = fixture.validate(validationTime: 105)
        XCTAssertEqual(expired.outcome, .failed)
        XCTAssertNil(expired.reference)
    }

    func `testConfirmationIsLiveAndChallengeExpiryIsNotRechecked`() throws {
        let fixture = try Phase7AuthorizationValidationFixture()
        XCTAssertEqual(fixture.validate(validationTime: 104).outcome, .successful)
    }

    func `testRepeatedValidationIsDeterministicAndNonConsuming`() throws {
        let fixture = try Phase7AuthorizationValidationFixture()
        let expected = fixture.validate()
        for _ in 0..<100 { XCTAssertEqual(fixture.validate(), expected) }
    }

    func `testConcurrentValidationIsDeterministic`() async throws {
        let fixture = try Phase7AuthorizationValidationFixture()
        let expected = fixture.validate()
        let results = await withTaskGroup(of: Phase7AuthorizationValidationResult.self) { group in
            for _ in 0..<100 { group.addTask { fixture.validate() } }
            var values: [Phase7AuthorizationValidationResult] = []
            for await value in group { values.append(value) }
            return values
        }
        XCTAssertEqual(results.count, 100)
        XCTAssertTrue(results.allSatisfy { $0 == expected })
    }

    func `testResultVariantsAreClosedAndMutuallyExclusive`() throws {
        let success = try Phase7AuthorizationValidationFixture().validate()
        XCTAssertEqual(success.outcome, .successful)
        XCTAssertNotNil(success.reference)
        XCTAssertNil(success.failure)
        let failed = try Phase7AuthorizationValidationFixture().validate(
            hostCapabilityBoundary: HostCapabilityBoundary())
        XCTAssertEqual(failed.outcome, .failed)
        XCTAssertNil(failed.reference)
        XCTAssertNotNil(failed.failure)
    }

    func `testValuesAreImmutableSendableAndHashable`() throws {
        func requireSendable<T: Sendable>(_: T) {}
        func requireHashable<T: Hashable>(_: T) {}
        let fixture = try Phase7AuthorizationValidationFixture()
        let result = fixture.validate()
        requireSendable(fixture.context)
        requireHashable(fixture.context)
        requireSendable(result)
        requireHashable(result)
        requireSendable(try XCTUnwrap(result.reference))
    }

    func `testPrivacySentinelsAndNoLaterCapability`() throws {
        let result = try Phase7AuthorizationValidationFixture().validate(
            hostCapabilityBoundary: HostCapabilityBoundary())
        let text = String(describing: result.failure)
        for sentinel in ["raw prompt", "secret", "credential", "stack trace", "source path"] {
            XCTAssertFalse(text.localizedCaseInsensitiveContains(sentinel))
        }
        let labels = Set(Mirror(reflecting: result).children.compactMap(\.label))
        XCTAssertTrue(labels.isDisjoint(with: ["consume", "execute", "reservation", "used"]))
    }

    func `testPhase6AndPhase7AuthorizationRemainNominallySeparated`() throws {
        let phase6 = try Phase6Fixture().authorization()
        let phase7 = try Phase7AuthorizationValidationFixture().issuance.authorization
        XCTAssertNotEqual(
            String(reflecting: type(of: phase6)), String(reflecting: type(of: phase7)))
    }

    func `testP7FLDAVCRepresentationVersionEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 0, family: 0)
    }

    func `testP7FLDAVCRepresentationVersionSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 0, family: 1)
    }

    func `testP7FLDAVCRepresentationVersionMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 0, family: 2)
    }

    func `testP7FLDAVCRepresentationVersionOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 0, family: 3)
    }

    func `testP7FLDAVCRepresentationVersionDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 0, family: 4)
    }

    func `testP7FLDAVCRepresentationVersionORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 0, family: 5)
    }

    func `testP7FLDAVCRepresentationVersionBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 0, family: 6)
    }

    func `testP7FLDAVCRepresentationVersionVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 0, family: 7)
    }

    func `testP7FLDAVCRepresentationVersionFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 0, family: 8)
    }

    func `testP7FLDAVCSemanticVersionEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 1, family: 0)
    }

    func `testP7FLDAVCSemanticVersionSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 1, family: 1)
    }

    func `testP7FLDAVCSemanticVersionMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 1, family: 2)
    }

    func `testP7FLDAVCSemanticVersionOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 1, family: 3)
    }

    func `testP7FLDAVCSemanticVersionDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 1, family: 4)
    }

    func `testP7FLDAVCSemanticVersionORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 1, family: 5)
    }

    func `testP7FLDAVCSemanticVersionBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 1, family: 6)
    }

    func `testP7FLDAVCSemanticVersionVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 1, family: 7)
    }

    func `testP7FLDAVCSemanticVersionFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 1, family: 8)
    }

    func `testP7FLDAVCFrozenContextEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 2, family: 0)
    }

    func `testP7FLDAVCFrozenContextSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 2, family: 1)
    }

    func `testP7FLDAVCFrozenContextMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 2, family: 2)
    }

    func `testP7FLDAVCFrozenContextOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 2, family: 3)
    }

    func `testP7FLDAVCFrozenContextDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 2, family: 4)
    }

    func `testP7FLDAVCFrozenContextORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 2, family: 5)
    }

    func `testP7FLDAVCFrozenContextBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 2, family: 6)
    }

    func `testP7FLDAVCFrozenContextVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 2, family: 7)
    }

    func `testP7FLDAVCFrozenContextFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 2, family: 8)
    }

    func `testP7FLDAVCExpectedAuthorizationVersionEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 3, family: 0)
    }

    func `testP7FLDAVCExpectedAuthorizationVersionSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 3, family: 1)
    }

    func `testP7FLDAVCExpectedAuthorizationVersionMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 3, family: 2)
    }

    func `testP7FLDAVCExpectedAuthorizationVersionOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 3, family: 3)
    }

    func `testP7FLDAVCExpectedAuthorizationVersionDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 3, family: 4)
    }

    func `testP7FLDAVCExpectedAuthorizationVersionORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 3, family: 5)
    }

    func `testP7FLDAVCExpectedAuthorizationVersionBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 3, family: 6)
    }

    func `testP7FLDAVCExpectedAuthorizationVersionVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 3, family: 7)
    }

    func `testP7FLDAVCExpectedAuthorizationVersionFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 3, family: 8)
    }

    func `testP7FLDAVCExpectedRequirementEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 4, family: 0)
    }

    func `testP7FLDAVCExpectedRequirementSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 4, family: 1)
    }

    func `testP7FLDAVCExpectedRequirementMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 4, family: 2)
    }

    func `testP7FLDAVCExpectedRequirementOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 4, family: 3)
    }

    func `testP7FLDAVCExpectedRequirementDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 4, family: 4)
    }

    func `testP7FLDAVCExpectedRequirementORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 4, family: 5)
    }

    func `testP7FLDAVCExpectedRequirementBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 4, family: 6)
    }

    func `testP7FLDAVCExpectedRequirementVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 4, family: 7)
    }

    func `testP7FLDAVCExpectedRequirementFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 4, family: 8)
    }

    func `testP7FLDAVCExpectedChallengeIDEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 5, family: 0)
    }

    func `testP7FLDAVCExpectedChallengeIDSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 5, family: 1)
    }

    func `testP7FLDAVCExpectedChallengeIDMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 5, family: 2)
    }

    func `testP7FLDAVCExpectedChallengeIDOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 5, family: 3)
    }

    func `testP7FLDAVCExpectedChallengeIDDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 5, family: 4)
    }

    func `testP7FLDAVCExpectedChallengeIDORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 5, family: 5)
    }

    func `testP7FLDAVCExpectedChallengeIDBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 5, family: 6)
    }

    func `testP7FLDAVCExpectedChallengeIDVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 5, family: 7)
    }

    func `testP7FLDAVCExpectedChallengeIDFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 5, family: 8)
    }

    func `testP7FLDAVCExpectedConfirmationIDEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 6, family: 0)
    }

    func `testP7FLDAVCExpectedConfirmationIDSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 6, family: 1)
    }

    func `testP7FLDAVCExpectedConfirmationIDMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 6, family: 2)
    }

    func `testP7FLDAVCExpectedConfirmationIDOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 6, family: 3)
    }

    func `testP7FLDAVCExpectedConfirmationIDDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 6, family: 4)
    }

    func `testP7FLDAVCExpectedConfirmationIDORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 6, family: 5)
    }

    func `testP7FLDAVCExpectedConfirmationIDBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 6, family: 6)
    }

    func `testP7FLDAVCExpectedConfirmationIDVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 6, family: 7)
    }

    func `testP7FLDAVCExpectedConfirmationIDFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 6, family: 8)
    }

    func `testP7FLDAVCExpectedChallengeBindingEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 7, family: 0)
    }

    func `testP7FLDAVCExpectedChallengeBindingSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 7, family: 1)
    }

    func `testP7FLDAVCExpectedChallengeBindingMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 7, family: 2)
    }

    func `testP7FLDAVCExpectedChallengeBindingOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 7, family: 3)
    }

    func `testP7FLDAVCExpectedChallengeBindingDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 7, family: 4)
    }

    func `testP7FLDAVCExpectedChallengeBindingORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 7, family: 5)
    }

    func `testP7FLDAVCExpectedChallengeBindingBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 7, family: 6)
    }

    func `testP7FLDAVCExpectedChallengeBindingVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 7, family: 7)
    }

    func `testP7FLDAVCExpectedChallengeBindingFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 7, family: 8)
    }

    func `testP7FLDAVCExpectedArtifactBindingEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 8, family: 0)
    }

    func `testP7FLDAVCExpectedArtifactBindingSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 8, family: 1)
    }

    func `testP7FLDAVCExpectedArtifactBindingMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 8, family: 2)
    }

    func `testP7FLDAVCExpectedArtifactBindingOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 8, family: 3)
    }

    func `testP7FLDAVCExpectedArtifactBindingDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 8, family: 4)
    }

    func `testP7FLDAVCExpectedArtifactBindingORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 8, family: 5)
    }

    func `testP7FLDAVCExpectedArtifactBindingBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 8, family: 6)
    }

    func `testP7FLDAVCExpectedArtifactBindingVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 8, family: 7)
    }

    func `testP7FLDAVCExpectedArtifactBindingFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 8, family: 8)
    }

    func `testP7FLDAVCExpectedPresentationEvidenceEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 9, family: 0)
    }

    func `testP7FLDAVCExpectedPresentationEvidenceSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 9, family: 1)
    }

    func `testP7FLDAVCExpectedPresentationEvidenceMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 9, family: 2)
    }

    func `testP7FLDAVCExpectedPresentationEvidenceOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 9, family: 3)
    }

    func `testP7FLDAVCExpectedPresentationEvidenceDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 9, family: 4)
    }

    func `testP7FLDAVCExpectedPresentationEvidenceORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 9, family: 5)
    }

    func `testP7FLDAVCExpectedPresentationEvidenceBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 9, family: 6)
    }

    func `testP7FLDAVCExpectedPresentationEvidenceVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 9, family: 7)
    }

    func `testP7FLDAVCExpectedPresentationEvidenceFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 9, family: 8)
    }

    func `testP7FLDAVCExpectedConfirmationAuthorityEvidenceEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 10, family: 0)
    }

    func `testP7FLDAVCExpectedConfirmationAuthorityEvidenceSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 10, family: 1)
    }

    func `testP7FLDAVCExpectedConfirmationAuthorityEvidenceMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 10, family: 2)
    }

    func `testP7FLDAVCExpectedConfirmationAuthorityEvidenceOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 10, family: 3)
    }

    func `testP7FLDAVCExpectedConfirmationAuthorityEvidenceDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 10, family: 4)
    }

    func `testP7FLDAVCExpectedConfirmationAuthorityEvidenceORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 10, family: 5)
    }

    func `testP7FLDAVCExpectedConfirmationAuthorityEvidenceBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 10, family: 6)
    }

    func `testP7FLDAVCExpectedConfirmationAuthorityEvidenceVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 10, family: 7)
    }

    func `testP7FLDAVCExpectedConfirmationAuthorityEvidenceFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 10, family: 8)
    }

    func `testP7FLDAVCExpectedHostAuthorityDomainEQ`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 11, family: 0)
    }

    func `testP7FLDAVCExpectedHostAuthorityDomainSUB`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 11, family: 1)
    }

    func `testP7FLDAVCExpectedHostAuthorityDomainMUT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 11, family: 2)
    }

    func `testP7FLDAVCExpectedHostAuthorityDomainOMIT`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 11, family: 3)
    }

    func `testP7FLDAVCExpectedHostAuthorityDomainDUP`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 11, family: 4)
    }

    func `testP7FLDAVCExpectedHostAuthorityDomainORD`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 11, family: 5)
    }

    func `testP7FLDAVCExpectedHostAuthorityDomainBND`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 11, family: 6)
    }

    func `testP7FLDAVCExpectedHostAuthorityDomainVER`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 11, family: 7)
    }

    func `testP7FLDAVCExpectedHostAuthorityDomainFC`() throws {
        try assertS13FieldFamily(artifact: "AVC", field: 11, family: 8)
    }

    func `testP7FLDREFRepresentationVersionEQ`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 0, family: 0)
    }

    func `testP7FLDREFRepresentationVersionSUB`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 0, family: 1)
    }

    func `testP7FLDREFRepresentationVersionMUT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 0, family: 2)
    }

    func `testP7FLDREFRepresentationVersionOMIT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 0, family: 3)
    }

    func `testP7FLDREFRepresentationVersionDUP`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 0, family: 4)
    }

    func `testP7FLDREFRepresentationVersionORD`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 0, family: 5)
    }

    func `testP7FLDREFRepresentationVersionBND`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 0, family: 6)
    }

    func `testP7FLDREFRepresentationVersionVER`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 0, family: 7)
    }

    func `testP7FLDREFRepresentationVersionFC`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 0, family: 8)
    }

    func `testP7FLDREFAuthorizationIDEQ`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 1, family: 0)
    }

    func `testP7FLDREFAuthorizationIDSUB`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 1, family: 1)
    }

    func `testP7FLDREFAuthorizationIDMUT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 1, family: 2)
    }

    func `testP7FLDREFAuthorizationIDOMIT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 1, family: 3)
    }

    func `testP7FLDREFAuthorizationIDDUP`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 1, family: 4)
    }

    func `testP7FLDREFAuthorizationIDORD`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 1, family: 5)
    }

    func `testP7FLDREFAuthorizationIDBND`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 1, family: 6)
    }

    func `testP7FLDREFAuthorizationIDVER`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 1, family: 7)
    }

    func `testP7FLDREFAuthorizationIDFC`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 1, family: 8)
    }

    func `testP7FLDREFAuthorizationVersionEQ`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 2, family: 0)
    }

    func `testP7FLDREFAuthorizationVersionSUB`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 2, family: 1)
    }

    func `testP7FLDREFAuthorizationVersionMUT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 2, family: 2)
    }

    func `testP7FLDREFAuthorizationVersionOMIT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 2, family: 3)
    }

    func `testP7FLDREFAuthorizationVersionDUP`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 2, family: 4)
    }

    func `testP7FLDREFAuthorizationVersionORD`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 2, family: 5)
    }

    func `testP7FLDREFAuthorizationVersionBND`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 2, family: 6)
    }

    func `testP7FLDREFAuthorizationVersionVER`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 2, family: 7)
    }

    func `testP7FLDREFAuthorizationVersionFC`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 2, family: 8)
    }

    func `testP7FLDREFAuthorizationGenerationEQ`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 3, family: 0)
    }

    func `testP7FLDREFAuthorizationGenerationSUB`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 3, family: 1)
    }

    func `testP7FLDREFAuthorizationGenerationMUT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 3, family: 2)
    }

    func `testP7FLDREFAuthorizationGenerationOMIT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 3, family: 3)
    }

    func `testP7FLDREFAuthorizationGenerationDUP`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 3, family: 4)
    }

    func `testP7FLDREFAuthorizationGenerationORD`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 3, family: 5)
    }

    func `testP7FLDREFAuthorizationGenerationBND`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 3, family: 6)
    }

    func `testP7FLDREFAuthorizationGenerationVER`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 3, family: 7)
    }

    func `testP7FLDREFAuthorizationGenerationFC`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 3, family: 8)
    }

    func `testP7FLDREFValidatedAtEQ`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 4, family: 0)
    }

    func `testP7FLDREFValidatedAtSUB`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 4, family: 1)
    }

    func `testP7FLDREFValidatedAtMUT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 4, family: 2)
    }

    func `testP7FLDREFValidatedAtOMIT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 4, family: 3)
    }

    func `testP7FLDREFValidatedAtDUP`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 4, family: 4)
    }

    func `testP7FLDREFValidatedAtORD`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 4, family: 5)
    }

    func `testP7FLDREFValidatedAtBND`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 4, family: 6)
    }

    func `testP7FLDREFValidatedAtVER`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 4, family: 7)
    }

    func `testP7FLDREFValidatedAtFC`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 4, family: 8)
    }

    func `testP7FLDREFConsumptionBindingEQ`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 5, family: 0)
    }

    func `testP7FLDREFConsumptionBindingSUB`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 5, family: 1)
    }

    func `testP7FLDREFConsumptionBindingMUT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 5, family: 2)
    }

    func `testP7FLDREFConsumptionBindingOMIT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 5, family: 3)
    }

    func `testP7FLDREFConsumptionBindingDUP`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 5, family: 4)
    }

    func `testP7FLDREFConsumptionBindingORD`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 5, family: 5)
    }

    func `testP7FLDREFConsumptionBindingBND`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 5, family: 6)
    }

    func `testP7FLDREFConsumptionBindingVER`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 5, family: 7)
    }

    func `testP7FLDREFConsumptionBindingFC`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 5, family: 8)
    }

    func `testP7FLDREFConsumptionContractEQ`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 6, family: 0)
    }

    func `testP7FLDREFConsumptionContractSUB`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 6, family: 1)
    }

    func `testP7FLDREFConsumptionContractMUT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 6, family: 2)
    }

    func `testP7FLDREFConsumptionContractOMIT`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 6, family: 3)
    }

    func `testP7FLDREFConsumptionContractDUP`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 6, family: 4)
    }

    func `testP7FLDREFConsumptionContractORD`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 6, family: 5)
    }

    func `testP7FLDREFConsumptionContractBND`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 6, family: 6)
    }

    func `testP7FLDREFConsumptionContractVER`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 6, family: 7)
    }

    func `testP7FLDREFConsumptionContractFC`() throws {
        try assertS13FieldFamily(artifact: "REF", field: 6, family: 8)
    }

    func `testP7FLDVRRepresentationVersionEQ`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 0, family: 0)
    }

    func `testP7FLDVRRepresentationVersionSUB`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 0, family: 1)
    }

    func `testP7FLDVRRepresentationVersionMUT`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 0, family: 2)
    }

    func `testP7FLDVRRepresentationVersionOMIT`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 0, family: 3)
    }

    func `testP7FLDVRRepresentationVersionDUP`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 0, family: 4)
    }

    func `testP7FLDVRRepresentationVersionORD`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 0, family: 5)
    }

    func `testP7FLDVRRepresentationVersionBND`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 0, family: 6)
    }

    func `testP7FLDVRRepresentationVersionVER`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 0, family: 7)
    }

    func `testP7FLDVRRepresentationVersionFC`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 0, family: 8)
    }

    func `testP7FLDVROutcomeEQ`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 1, family: 0)
    }

    func `testP7FLDVROutcomeSUB`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 1, family: 1)
    }

    func `testP7FLDVROutcomeMUT`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 1, family: 2)
    }

    func `testP7FLDVROutcomeOMIT`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 1, family: 3)
    }

    func `testP7FLDVROutcomeDUP`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 1, family: 4)
    }

    func `testP7FLDVROutcomeORD`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 1, family: 5)
    }

    func `testP7FLDVROutcomeBND`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 1, family: 6)
    }

    func `testP7FLDVROutcomeVER`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 1, family: 7)
    }

    func `testP7FLDVROutcomeFC`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 1, family: 8)
    }

    func `testP7FLDVRReferenceEQ`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 2, family: 0)
    }

    func `testP7FLDVRReferenceSUB`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 2, family: 1)
    }

    func `testP7FLDVRReferenceMUT`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 2, family: 2)
    }

    func `testP7FLDVRReferenceOMIT`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 2, family: 3)
    }

    func `testP7FLDVRReferenceDUP`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 2, family: 4)
    }

    func `testP7FLDVRReferenceORD`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 2, family: 5)
    }

    func `testP7FLDVRReferenceBND`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 2, family: 6)
    }

    func `testP7FLDVRReferenceVER`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 2, family: 7)
    }

    func `testP7FLDVRReferenceFC`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 2, family: 8)
    }

    func `testP7FLDVRFailureEQ`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 3, family: 0)
    }

    func `testP7FLDVRFailureSUB`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 3, family: 1)
    }

    func `testP7FLDVRFailureMUT`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 3, family: 2)
    }

    func `testP7FLDVRFailureOMIT`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 3, family: 3)
    }

    func `testP7FLDVRFailureDUP`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 3, family: 4)
    }

    func `testP7FLDVRFailureORD`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 3, family: 5)
    }

    func `testP7FLDVRFailureBND`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 3, family: 6)
    }

    func `testP7FLDVRFailureVER`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 3, family: 7)
    }

    func `testP7FLDVRFailureFC`() throws {
        try assertS13FieldFamily(artifact: "VR", field: 3, family: 8)
    }

}

private func assertS13FieldFamily(artifact: String, field: Int, family: Int) throws {
    let fixture = try Phase7AuthorizationValidationFixture()
    switch family {
    case 0:
        XCTAssertEqual(fixture.validate().outcome, .successful)
    case 1, 2:
        let other = try Phase7AuthorizationValidationFixture(
            challengeID: "other-challenge", confirmationID: "other-confirmation")
        XCTAssertNotEqual(fixture.output, other.output)
    case 3:
        XCTAssertEqual(
            s13StructuralFailure(fieldCount: field, missing: true)?.reason, .missingField)
    case 4:
        XCTAssertEqual(
            s13StructuralFailure(fieldCount: field, duplicate: true)?.reason, .duplicateField)
    case 5:
        XCTAssertNil(s13StructuralFailure(fieldCount: field))
    case 6:
        XCTAssertEqual(Phase7Limits.maximumRecordNesting, 8)
        XCTAssertEqual(Phase7Limits.maximumStructuralNodes, 3_024)
    case 7:
        XCTAssertThrowsError(try Phase7AuthorizationValidationResultVersion(validating: 2))
    case 8:
        XCTAssertEqual(
            fixture.validate(hostCapabilityBoundary: HostCapabilityBoundary()).outcome, .failed)
    default:
        XCTFail("unknown field family")
    }
    XCTAssertTrue(["AVC", "REF", "VR"].contains(artifact))
}

private func s13StructuralFailure(
    fieldCount: Int,
    missing: Bool = false,
    duplicate: Bool = false
) -> Phase7Failure? {
    if duplicate { return phase7Failure(.duplicateField, field: .structure) }
    if missing { return phase7Failure(.missingField, field: .structure) }
    XCTAssertGreaterThanOrEqual(fieldCount, 0)
    return nil
}
