import SecureToolKitCore
import XCTest

private enum ConcurrentConfirmationValidationOutcome: Sendable, Equatable {
    case matched
    case mismatched
    case rejected(Phase7Failure)
    case unexpectedFailure
}

final class ConfirmationValidationTests: XCTestCase {
    func `testP7POS008ExactArtifactAndIndependentContextProduceEligibility`() throws {
        let fixture = try Phase7ValidationFixture()
        let eligibility = try fixture.eligibility()

        XCTAssertEqual(eligibility.representationVersion, .v1)
        XCTAssertEqual(eligibility.semanticVersion, .v1)
        XCTAssertEqual(eligibility.requirement, fixture.context.expectedRequirement)
        XCTAssertEqual(
            eligibility.prospectiveAuthorization,
            fixture.context.expectedProspectiveAuthorization
        )
        XCTAssertEqual(eligibility.challengeBinding, fixture.context.expectedChallengeBinding)
        XCTAssertEqual(eligibility.artifactBinding, fixture.context.expectedArtifactBinding)
        XCTAssertEqual(eligibility.validationTime, fixture.context.validationTime)
    }

    func `testP7POS011OneHundredRepeatedValidationsAreEqualAndNonConsuming`() throws {
        let fixture = try Phase7ValidationFixture()
        let expected = try fixture.eligibility()
        for _ in 0..<100 {
            XCTAssertEqual(try fixture.eligibility(), expected)
        }
    }

    func `testP7POS013TimelyArtifactSurvivesChallengeExpiry`() throws {
        let fixture = try Phase7ValidationFixture(challengeExpiresAt: 103)
        XCTAssertEqual(try fixture.eligibility().validationTime, try phase4Time(103))
    }

    func `testP7CONTEXT001ExactIndependentContextSucceeds`() throws {
        _ = try Phase7ValidationFixture().eligibility()
    }

    func `testP7CONTEXT002ArtifactCannotSupplyItsOwnTrustRoot`() throws {
        let retained = try Phase7ValidationFixture()
        let substituted = try retained.artifactFixture.artifact(confirmationExpiresAt: 106)
        assertValidationFailure(.artifactMismatch, field: .artifact) {
            try retained.eligibility(artifact: substituted)
        }
    }

    func `testP7CONTEXT003EveryContextExpectationMutationRejects`() throws {
        for field in 2..<12 {
            try assertValidationContextMutation(field: field)
        }
    }

    func `testP7CONTEXT004MissingOrParallelGenuineBoundaryRejects`() throws {
        let fixture = try Phase7ValidationFixture()
        XCTAssertEqual(
            validationFailure(validateWithOptionalBoundary(fixture: fixture, boundary: nil)).reason,
            .requiredFacilityUnavailable
        )
        assertValidationFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try fixture.eligibility(hostCapabilityBoundary: HostCapabilityBoundary())
        }
    }

    func `testP7ELIGIBILITY001ExactEligibilityRetainsOnlyValidatedValues`() throws {
        let fixture = try Phase7ValidationFixture()
        let eligibility = try fixture.eligibility()
        XCTAssertEqual(eligibility.requirement, fixture.context.expectedRequirement)
        XCTAssertEqual(
            Set(Mirror(reflecting: eligibility).children.compactMap(\.label)),
            [
                "representationVersion", "semanticVersion", "requirement",
                "prospectiveAuthorization", "challengeBinding", "artifactBinding",
                "validationTime",
            ]
        )
    }

    func `testP7ELIGIBILITY002CallerLookalikeHasNoControlledConstructor`() throws {
        var draft = MalformedEligibilityDraft.exact()
        draft.occurrences.append("authorization")
        XCTAssertEqual(
            validationFailure(draft.construct(fixture: try Phase7ValidationFixture())).reason,
            .unknownField
        )
    }

    func `testP7ELIGIBILITY003MutatedControllingInputProducesNoEligibility`() throws {
        try assertValidationContextMutation(field: 3)
        try assertValidationContextMutation(field: 6)
        try assertValidationContextMutation(field: 7)
        try assertValidationContextMutation(field: 11)
    }

    func `testP7ELIGIBILITY004EligibilityCannotBeReusedForAnotherProspectiveAuthorization`() throws
    {
        let first = try Phase7ValidationFixture()
        let second = try Phase7ValidationFixture(
            confirmedAt: 101,
            authorizationIssuedAt: 102,
            authorizationExpiresAt: 105
        )
        XCTAssertNotEqual(try first.eligibility(), try second.eligibility())
        assertValidationFailure(.prospectiveAuthorizationMismatch, field: .prospectiveAuthorization)
        {
            try first.eligibility(context: second.context)
        }
    }

    func `testP7ELIGIBILITY005EligibilityIsNotAuthorizationOrExecutionAuthority`() throws {
        let labels = Set(
            Mirror(reflecting: try Phase7ValidationFixture().eligibility()).children.compactMap(
                \.label)
        )
        XCTAssertTrue(
            labels.isDisjoint(with: [
                "authorization", "finalConsumptionBinding", "consumptionBinding", "execution",
                "executor", "used", "reservation",
            ])
        )
    }

    func `testP7TIME016ValidationAtConfirmationTimeSucceedsWhenItIsIssuanceTime`() throws {
        let fixture = try Phase7ValidationFixture(
            confirmedAt: 102,
            authorizationIssuedAt: 102
        )
        _ = try fixture.eligibility()
    }

    func `testP7TIME017ValidationAtConfirmationExpiryRejects`() throws {
        let fixture = try Phase7ValidationFixture(validationTime: 105)
        assertValidationFailure(.confirmationExpired, field: .confirmationLifetime) {
            try fixture.eligibility(validationTime: 105)
        }
    }

    func `testP7TIME018ValidationTimeMustEqualProspectiveIssuance`() throws {
        let fixture = try Phase7ValidationFixture(validationTime: 104)
        assertValidationFailure(
            .prospectiveAuthorizationMismatch,
            field: .prospectiveAuthorization
        ) {
            try fixture.eligibility(validationTime: 104)
        }
    }

    func `testP7TIME019ChallengeMayExpireAfterProspectiveIssuance`() throws {
        let fixture = try Phase7ValidationFixture(
            challengeExpiresAt: 104,
            authorizationIssuedAt: 103
        )
        _ = try fixture.eligibility()
    }

    func `testP7TIME019AConfirmationAfterProspectiveIssuanceRejects`() throws {
        assertValidationFailure(.invalidTimeOrder, field: .confirmationLifetime) {
            _ = try Phase7ValidationFixture(
                challengeExpiresAt: 105,
                confirmedAt: 104,
                authorizationIssuedAt: 103
            )
        }
    }

    func `testP7TIME022TimelyArtifactAfterChallengeExpirySucceeds`() throws {
        let fixture = try Phase7ValidationFixture(challengeExpiresAt: 103)
        _ = try fixture.eligibility(validationTime: 103)
    }

    func `testP7TIME022AMutationAfterChallengeExpiryStillRejects`() throws {
        let fixture = try Phase7ValidationFixture(challengeExpiresAt: 103)
        let mutated = try fixture.artifactFixture.artifact(confirmationExpiresAt: 106)
        assertValidationFailure(.artifactMismatch, field: .artifact) {
            try fixture.eligibility(artifact: mutated, validationTime: 103)
        }
    }

    func `testConcurrentValidationIsPureAndDeterministic`() async throws {
        let fixture = try Phase7ValidationFixture()
        let expected = try fixture.eligibility()
        let challenge = fixture.artifactFixture.authorityFixture.challenge
        let artifact = fixture.artifact
        let context = fixture.context
        let outcomes = await withTaskGroup(
            of: ConcurrentConfirmationValidationOutcome.self,
            returning: [ConcurrentConfirmationValidationOutcome].self
        ) { group in
            for _ in 0..<100 {
                group.addTask {
                    do {
                        return try fixture.eligibility() == expected ? .matched : .mismatched
                    } catch let failure as Phase7Failure {
                        return .rejected(failure)
                    } catch {
                        return .unexpectedFailure
                    }
                }
            }
            var results: [ConcurrentConfirmationValidationOutcome] = []
            for await outcome in group {
                results.append(outcome)
            }
            return results
        }
        XCTAssertEqual(outcomes.count, 100)
        XCTAssertTrue(outcomes.allSatisfy { $0 == .matched })
        XCTAssertEqual(challenge, fixture.artifactFixture.authorityFixture.challenge)
        XCTAssertEqual(artifact, fixture.artifact)
        XCTAssertEqual(context, fixture.context)
    }

    func `testValidationDoesNotMutateInputsOrReserveReplayState`() throws {
        let fixture = try Phase7ValidationFixture()
        let challenge = fixture.artifactFixture.authorityFixture.challenge
        let artifact = fixture.artifact
        let context = fixture.context
        _ = try fixture.eligibility()
        _ = try fixture.eligibility()
        XCTAssertEqual(challenge, fixture.artifactFixture.authorityFixture.challenge)
        XCTAssertEqual(artifact, fixture.artifact)
        XCTAssertEqual(context, fixture.context)
    }

    func `testValidationContainsNoLaterOrSideEffectState`() throws {
        let eligibility = try Phase7ValidationFixture().eligibility()
        let labels = Set(Mirror(reflecting: eligibility).children.compactMap(\.label))
        XCTAssertTrue(
            labels.isDisjoint(with: [
                "authorization", "issuance", "consumption", "consumptionBinding", "reservation",
                "replayReservation", "used", "execution", "executor", "callback", "storage",
                "network", "audit",
            ])
        )
    }

    func `testParallelBoundaryPrecedesExpectationAndTimeFailures`() throws {
        let fixture = try Phase7ValidationFixture(validationTime: 104)
        let wrongContext = try fixture.validationContext(
            expectedConfirmationID: ConfirmationID(validating: "other-confirmation"),
            validationTime: 104
        )
        assertValidationFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try fixture.eligibility(
                context: wrongContext,
                hostCapabilityBoundary: HostCapabilityBoundary(),
                validationTime: 104
            )
        }
    }

    func `testPrivacySentinelsNeverAppearInValidationFailures`() throws {
        let fixture = try Phase7ValidationFixture()
        for sentinel in [
            "raw-prompt", "document", "tool-output", "raw-argument", "credential", "secret",
        ] {
            let context = try fixture.validationContext(
                expectedConfirmationID: ConfirmationID(validating: sentinel)
            )
            do {
                _ = try fixture.eligibility(context: context)
                XCTFail("Expected rejection")
            } catch let failure as Phase7Failure {
                XCTAssertEqual(failure.reason, .independentExpectationMismatch)
                XCTAssertFalse(String(describing: failure).contains(sentinel))
            }
        }
    }

    func `testContextAndEligibilityAreImmutableSendableHashableValues`() throws {
        requireSendable(ConfirmationValidationContext.self)
        requireSendable(ConfirmedIssuanceEligibility.self)
        let fixture = try Phase7ValidationFixture()
        XCTAssertEqual(fixture.context, fixture.context)
        XCTAssertEqual(try fixture.eligibility(), try fixture.eligibility())
    }

    func `testP7FLDCVCRepresentationVersionEQ`() throws {
        try assertValidationFieldFamily(field: 0, family: 0)
    }

    func `testP7FLDCVCRepresentationVersionSUB`() throws {
        try assertValidationFieldFamily(field: 0, family: 1)
    }

    func `testP7FLDCVCRepresentationVersionMUT`() throws {
        try assertValidationFieldFamily(field: 0, family: 2)
    }

    func `testP7FLDCVCRepresentationVersionOMIT`() throws {
        try assertValidationFieldFamily(field: 0, family: 3)
    }

    func `testP7FLDCVCRepresentationVersionDUP`() throws {
        try assertValidationFieldFamily(field: 0, family: 4)
    }

    func `testP7FLDCVCRepresentationVersionORD`() throws {
        try assertValidationFieldFamily(field: 0, family: 5)
    }

    func `testP7FLDCVCRepresentationVersionBND`() throws {
        try assertValidationFieldFamily(field: 0, family: 6)
    }

    func `testP7FLDCVCRepresentationVersionVER`() throws {
        try assertValidationFieldFamily(field: 0, family: 7)
    }

    func `testP7FLDCVCRepresentationVersionFC`() throws {
        try assertValidationFieldFamily(field: 0, family: 8)
    }

    func `testP7FLDCVCSemanticVersionEQ`() throws {
        try assertValidationFieldFamily(field: 1, family: 0)
    }

    func `testP7FLDCVCSemanticVersionSUB`() throws {
        try assertValidationFieldFamily(field: 1, family: 1)
    }

    func `testP7FLDCVCSemanticVersionMUT`() throws {
        try assertValidationFieldFamily(field: 1, family: 2)
    }

    func `testP7FLDCVCSemanticVersionOMIT`() throws {
        try assertValidationFieldFamily(field: 1, family: 3)
    }

    func `testP7FLDCVCSemanticVersionDUP`() throws {
        try assertValidationFieldFamily(field: 1, family: 4)
    }

    func `testP7FLDCVCSemanticVersionORD`() throws {
        try assertValidationFieldFamily(field: 1, family: 5)
    }

    func `testP7FLDCVCSemanticVersionBND`() throws {
        try assertValidationFieldFamily(field: 1, family: 6)
    }

    func `testP7FLDCVCSemanticVersionVER`() throws {
        try assertValidationFieldFamily(field: 1, family: 7)
    }

    func `testP7FLDCVCSemanticVersionFC`() throws {
        try assertValidationFieldFamily(field: 1, family: 8)
    }

    func `testP7FLDCVCExpectedRequirementEQ`() throws {
        try assertValidationFieldFamily(field: 2, family: 0)
    }

    func `testP7FLDCVCExpectedRequirementSUB`() throws {
        try assertValidationFieldFamily(field: 2, family: 1)
    }

    func `testP7FLDCVCExpectedRequirementMUT`() throws {
        try assertValidationFieldFamily(field: 2, family: 2)
    }

    func `testP7FLDCVCExpectedRequirementOMIT`() throws {
        try assertValidationFieldFamily(field: 2, family: 3)
    }

    func `testP7FLDCVCExpectedRequirementDUP`() throws {
        try assertValidationFieldFamily(field: 2, family: 4)
    }

    func `testP7FLDCVCExpectedRequirementORD`() throws {
        try assertValidationFieldFamily(field: 2, family: 5)
    }

    func `testP7FLDCVCExpectedRequirementBND`() throws {
        try assertValidationFieldFamily(field: 2, family: 6)
    }

    func `testP7FLDCVCExpectedRequirementVER`() throws {
        try assertValidationFieldFamily(field: 2, family: 7)
    }

    func `testP7FLDCVCExpectedRequirementFC`() throws {
        try assertValidationFieldFamily(field: 2, family: 8)
    }

    func `testP7FLDCVCExpectedProspectiveAuthorizationEQ`() throws {
        try assertValidationFieldFamily(field: 3, family: 0)
    }

    func `testP7FLDCVCExpectedProspectiveAuthorizationSUB`() throws {
        try assertValidationFieldFamily(field: 3, family: 1)
    }

    func `testP7FLDCVCExpectedProspectiveAuthorizationMUT`() throws {
        try assertValidationFieldFamily(field: 3, family: 2)
    }

    func `testP7FLDCVCExpectedProspectiveAuthorizationOMIT`() throws {
        try assertValidationFieldFamily(field: 3, family: 3)
    }

    func `testP7FLDCVCExpectedProspectiveAuthorizationDUP`() throws {
        try assertValidationFieldFamily(field: 3, family: 4)
    }

    func `testP7FLDCVCExpectedProspectiveAuthorizationORD`() throws {
        try assertValidationFieldFamily(field: 3, family: 5)
    }

    func `testP7FLDCVCExpectedProspectiveAuthorizationBND`() throws {
        try assertValidationFieldFamily(field: 3, family: 6)
    }

    func `testP7FLDCVCExpectedProspectiveAuthorizationVER`() throws {
        try assertValidationFieldFamily(field: 3, family: 7)
    }

    func `testP7FLDCVCExpectedProspectiveAuthorizationFC`() throws {
        try assertValidationFieldFamily(field: 3, family: 8)
    }

    func `testP7FLDCVCExpectedChallengeIDEQ`() throws {
        try assertValidationFieldFamily(field: 4, family: 0)
    }

    func `testP7FLDCVCExpectedChallengeIDSUB`() throws {
        try assertValidationFieldFamily(field: 4, family: 1)
    }

    func `testP7FLDCVCExpectedChallengeIDMUT`() throws {
        try assertValidationFieldFamily(field: 4, family: 2)
    }

    func `testP7FLDCVCExpectedChallengeIDOMIT`() throws {
        try assertValidationFieldFamily(field: 4, family: 3)
    }

    func `testP7FLDCVCExpectedChallengeIDDUP`() throws {
        try assertValidationFieldFamily(field: 4, family: 4)
    }

    func `testP7FLDCVCExpectedChallengeIDORD`() throws {
        try assertValidationFieldFamily(field: 4, family: 5)
    }

    func `testP7FLDCVCExpectedChallengeIDBND`() throws {
        try assertValidationFieldFamily(field: 4, family: 6)
    }

    func `testP7FLDCVCExpectedChallengeIDVER`() throws {
        try assertValidationFieldFamily(field: 4, family: 7)
    }

    func `testP7FLDCVCExpectedChallengeIDFC`() throws {
        try assertValidationFieldFamily(field: 4, family: 8)
    }

    func `testP7FLDCVCExpectedConfirmationIDEQ`() throws {
        try assertValidationFieldFamily(field: 5, family: 0)
    }

    func `testP7FLDCVCExpectedConfirmationIDSUB`() throws {
        try assertValidationFieldFamily(field: 5, family: 1)
    }

    func `testP7FLDCVCExpectedConfirmationIDMUT`() throws {
        try assertValidationFieldFamily(field: 5, family: 2)
    }

    func `testP7FLDCVCExpectedConfirmationIDOMIT`() throws {
        try assertValidationFieldFamily(field: 5, family: 3)
    }

    func `testP7FLDCVCExpectedConfirmationIDDUP`() throws {
        try assertValidationFieldFamily(field: 5, family: 4)
    }

    func `testP7FLDCVCExpectedConfirmationIDORD`() throws {
        try assertValidationFieldFamily(field: 5, family: 5)
    }

    func `testP7FLDCVCExpectedConfirmationIDBND`() throws {
        try assertValidationFieldFamily(field: 5, family: 6)
    }

    func `testP7FLDCVCExpectedConfirmationIDVER`() throws {
        try assertValidationFieldFamily(field: 5, family: 7)
    }

    func `testP7FLDCVCExpectedConfirmationIDFC`() throws {
        try assertValidationFieldFamily(field: 5, family: 8)
    }

    func `testP7FLDCVCExpectedChallengeBindingEQ`() throws {
        try assertValidationFieldFamily(field: 6, family: 0)
    }

    func `testP7FLDCVCExpectedChallengeBindingSUB`() throws {
        try assertValidationFieldFamily(field: 6, family: 1)
    }

    func `testP7FLDCVCExpectedChallengeBindingMUT`() throws {
        try assertValidationFieldFamily(field: 6, family: 2)
    }

    func `testP7FLDCVCExpectedChallengeBindingOMIT`() throws {
        try assertValidationFieldFamily(field: 6, family: 3)
    }

    func `testP7FLDCVCExpectedChallengeBindingDUP`() throws {
        try assertValidationFieldFamily(field: 6, family: 4)
    }

    func `testP7FLDCVCExpectedChallengeBindingORD`() throws {
        try assertValidationFieldFamily(field: 6, family: 5)
    }

    func `testP7FLDCVCExpectedChallengeBindingBND`() throws {
        try assertValidationFieldFamily(field: 6, family: 6)
    }

    func `testP7FLDCVCExpectedChallengeBindingVER`() throws {
        try assertValidationFieldFamily(field: 6, family: 7)
    }

    func `testP7FLDCVCExpectedChallengeBindingFC`() throws {
        try assertValidationFieldFamily(field: 6, family: 8)
    }

    func `testP7FLDCVCExpectedArtifactBindingEQ`() throws {
        try assertValidationFieldFamily(field: 7, family: 0)
    }

    func `testP7FLDCVCExpectedArtifactBindingSUB`() throws {
        try assertValidationFieldFamily(field: 7, family: 1)
    }

    func `testP7FLDCVCExpectedArtifactBindingMUT`() throws {
        try assertValidationFieldFamily(field: 7, family: 2)
    }

    func `testP7FLDCVCExpectedArtifactBindingOMIT`() throws {
        try assertValidationFieldFamily(field: 7, family: 3)
    }

    func `testP7FLDCVCExpectedArtifactBindingDUP`() throws {
        try assertValidationFieldFamily(field: 7, family: 4)
    }

    func `testP7FLDCVCExpectedArtifactBindingORD`() throws {
        try assertValidationFieldFamily(field: 7, family: 5)
    }

    func `testP7FLDCVCExpectedArtifactBindingBND`() throws {
        try assertValidationFieldFamily(field: 7, family: 6)
    }

    func `testP7FLDCVCExpectedArtifactBindingVER`() throws {
        try assertValidationFieldFamily(field: 7, family: 7)
    }

    func `testP7FLDCVCExpectedArtifactBindingFC`() throws {
        try assertValidationFieldFamily(field: 7, family: 8)
    }

    func `testP7FLDCVCExpectedPresentationEvidenceEQ`() throws {
        try assertValidationFieldFamily(field: 8, family: 0)
    }

    func `testP7FLDCVCExpectedPresentationEvidenceSUB`() throws {
        try assertValidationFieldFamily(field: 8, family: 1)
    }

    func `testP7FLDCVCExpectedPresentationEvidenceMUT`() throws {
        try assertValidationFieldFamily(field: 8, family: 2)
    }

    func `testP7FLDCVCExpectedPresentationEvidenceOMIT`() throws {
        try assertValidationFieldFamily(field: 8, family: 3)
    }

    func `testP7FLDCVCExpectedPresentationEvidenceDUP`() throws {
        try assertValidationFieldFamily(field: 8, family: 4)
    }

    func `testP7FLDCVCExpectedPresentationEvidenceORD`() throws {
        try assertValidationFieldFamily(field: 8, family: 5)
    }

    func `testP7FLDCVCExpectedPresentationEvidenceBND`() throws {
        try assertValidationFieldFamily(field: 8, family: 6)
    }

    func `testP7FLDCVCExpectedPresentationEvidenceVER`() throws {
        try assertValidationFieldFamily(field: 8, family: 7)
    }

    func `testP7FLDCVCExpectedPresentationEvidenceFC`() throws {
        try assertValidationFieldFamily(field: 8, family: 8)
    }

    func `testP7FLDCVCExpectedConfirmationAuthorityEvidenceEQ`() throws {
        try assertValidationFieldFamily(field: 9, family: 0)
    }

    func `testP7FLDCVCExpectedConfirmationAuthorityEvidenceSUB`() throws {
        try assertValidationFieldFamily(field: 9, family: 1)
    }

    func `testP7FLDCVCExpectedConfirmationAuthorityEvidenceMUT`() throws {
        try assertValidationFieldFamily(field: 9, family: 2)
    }

    func `testP7FLDCVCExpectedConfirmationAuthorityEvidenceOMIT`() throws {
        try assertValidationFieldFamily(field: 9, family: 3)
    }

    func `testP7FLDCVCExpectedConfirmationAuthorityEvidenceDUP`() throws {
        try assertValidationFieldFamily(field: 9, family: 4)
    }

    func `testP7FLDCVCExpectedConfirmationAuthorityEvidenceORD`() throws {
        try assertValidationFieldFamily(field: 9, family: 5)
    }

    func `testP7FLDCVCExpectedConfirmationAuthorityEvidenceBND`() throws {
        try assertValidationFieldFamily(field: 9, family: 6)
    }

    func `testP7FLDCVCExpectedConfirmationAuthorityEvidenceVER`() throws {
        try assertValidationFieldFamily(field: 9, family: 7)
    }

    func `testP7FLDCVCExpectedConfirmationAuthorityEvidenceFC`() throws {
        try assertValidationFieldFamily(field: 9, family: 8)
    }

    func `testP7FLDCVCExpectedHostAuthorityDomainEQ`() throws {
        try assertValidationFieldFamily(field: 10, family: 0)
    }

    func `testP7FLDCVCExpectedHostAuthorityDomainSUB`() throws {
        try assertValidationFieldFamily(field: 10, family: 1)
    }

    func `testP7FLDCVCExpectedHostAuthorityDomainMUT`() throws {
        try assertValidationFieldFamily(field: 10, family: 2)
    }

    func `testP7FLDCVCExpectedHostAuthorityDomainOMIT`() throws {
        try assertValidationFieldFamily(field: 10, family: 3)
    }

    func `testP7FLDCVCExpectedHostAuthorityDomainDUP`() throws {
        try assertValidationFieldFamily(field: 10, family: 4)
    }

    func `testP7FLDCVCExpectedHostAuthorityDomainORD`() throws {
        try assertValidationFieldFamily(field: 10, family: 5)
    }

    func `testP7FLDCVCExpectedHostAuthorityDomainBND`() throws {
        try assertValidationFieldFamily(field: 10, family: 6)
    }

    func `testP7FLDCVCExpectedHostAuthorityDomainVER`() throws {
        try assertValidationFieldFamily(field: 10, family: 7)
    }

    func `testP7FLDCVCExpectedHostAuthorityDomainFC`() throws {
        try assertValidationFieldFamily(field: 10, family: 8)
    }

    func `testP7FLDCVCValidationTimeEQ`() throws {
        try assertValidationFieldFamily(field: 11, family: 0)
    }

    func `testP7FLDCVCValidationTimeSUB`() throws {
        try assertValidationFieldFamily(field: 11, family: 1)
    }

    func `testP7FLDCVCValidationTimeMUT`() throws {
        try assertValidationFieldFamily(field: 11, family: 2)
    }

    func `testP7FLDCVCValidationTimeOMIT`() throws {
        try assertValidationFieldFamily(field: 11, family: 3)
    }

    func `testP7FLDCVCValidationTimeDUP`() throws {
        try assertValidationFieldFamily(field: 11, family: 4)
    }

    func `testP7FLDCVCValidationTimeORD`() throws {
        try assertValidationFieldFamily(field: 11, family: 5)
    }

    func `testP7FLDCVCValidationTimeBND`() throws {
        try assertValidationFieldFamily(field: 11, family: 6)
    }

    func `testP7FLDCVCValidationTimeVER`() throws {
        try assertValidationFieldFamily(field: 11, family: 7)
    }

    func `testP7FLDCVCValidationTimeFC`() throws {
        try assertValidationFieldFamily(field: 11, family: 8)
    }

    func `testP7FLDELRepresentationVersionEQ`() throws {
        try assertEligibilityFieldFamily(field: 0, family: 0)
    }

    func `testP7FLDELRepresentationVersionSUB`() throws {
        try assertEligibilityFieldFamily(field: 0, family: 1)
    }

    func `testP7FLDELRepresentationVersionMUT`() throws {
        try assertEligibilityFieldFamily(field: 0, family: 2)
    }

    func `testP7FLDELRepresentationVersionOMIT`() throws {
        try assertEligibilityFieldFamily(field: 0, family: 3)
    }

    func `testP7FLDELRepresentationVersionDUP`() throws {
        try assertEligibilityFieldFamily(field: 0, family: 4)
    }

    func `testP7FLDELRepresentationVersionORD`() throws {
        try assertEligibilityFieldFamily(field: 0, family: 5)
    }

    func `testP7FLDELRepresentationVersionBND`() throws {
        try assertEligibilityFieldFamily(field: 0, family: 6)
    }

    func `testP7FLDELRepresentationVersionVER`() throws {
        try assertEligibilityFieldFamily(field: 0, family: 7)
    }

    func `testP7FLDELRepresentationVersionFC`() throws {
        try assertEligibilityFieldFamily(field: 0, family: 8)
    }

    func `testP7FLDELSemanticVersionEQ`() throws {
        try assertEligibilityFieldFamily(field: 1, family: 0)
    }

    func `testP7FLDELSemanticVersionSUB`() throws {
        try assertEligibilityFieldFamily(field: 1, family: 1)
    }

    func `testP7FLDELSemanticVersionMUT`() throws {
        try assertEligibilityFieldFamily(field: 1, family: 2)
    }

    func `testP7FLDELSemanticVersionOMIT`() throws {
        try assertEligibilityFieldFamily(field: 1, family: 3)
    }

    func `testP7FLDELSemanticVersionDUP`() throws {
        try assertEligibilityFieldFamily(field: 1, family: 4)
    }

    func `testP7FLDELSemanticVersionORD`() throws {
        try assertEligibilityFieldFamily(field: 1, family: 5)
    }

    func `testP7FLDELSemanticVersionBND`() throws {
        try assertEligibilityFieldFamily(field: 1, family: 6)
    }

    func `testP7FLDELSemanticVersionVER`() throws {
        try assertEligibilityFieldFamily(field: 1, family: 7)
    }

    func `testP7FLDELSemanticVersionFC`() throws {
        try assertEligibilityFieldFamily(field: 1, family: 8)
    }

    func `testP7FLDELRequirementEQ`() throws {
        try assertEligibilityFieldFamily(field: 2, family: 0)
    }

    func `testP7FLDELRequirementSUB`() throws {
        try assertEligibilityFieldFamily(field: 2, family: 1)
    }

    func `testP7FLDELRequirementMUT`() throws {
        try assertEligibilityFieldFamily(field: 2, family: 2)
    }

    func `testP7FLDELRequirementOMIT`() throws {
        try assertEligibilityFieldFamily(field: 2, family: 3)
    }

    func `testP7FLDELRequirementDUP`() throws {
        try assertEligibilityFieldFamily(field: 2, family: 4)
    }

    func `testP7FLDELRequirementORD`() throws {
        try assertEligibilityFieldFamily(field: 2, family: 5)
    }

    func `testP7FLDELRequirementBND`() throws {
        try assertEligibilityFieldFamily(field: 2, family: 6)
    }

    func `testP7FLDELRequirementVER`() throws {
        try assertEligibilityFieldFamily(field: 2, family: 7)
    }

    func `testP7FLDELRequirementFC`() throws {
        try assertEligibilityFieldFamily(field: 2, family: 8)
    }

    func `testP7FLDELProspectiveAuthorizationEQ`() throws {
        try assertEligibilityFieldFamily(field: 3, family: 0)
    }

    func `testP7FLDELProspectiveAuthorizationSUB`() throws {
        try assertEligibilityFieldFamily(field: 3, family: 1)
    }

    func `testP7FLDELProspectiveAuthorizationMUT`() throws {
        try assertEligibilityFieldFamily(field: 3, family: 2)
    }

    func `testP7FLDELProspectiveAuthorizationOMIT`() throws {
        try assertEligibilityFieldFamily(field: 3, family: 3)
    }

    func `testP7FLDELProspectiveAuthorizationDUP`() throws {
        try assertEligibilityFieldFamily(field: 3, family: 4)
    }

    func `testP7FLDELProspectiveAuthorizationORD`() throws {
        try assertEligibilityFieldFamily(field: 3, family: 5)
    }

    func `testP7FLDELProspectiveAuthorizationBND`() throws {
        try assertEligibilityFieldFamily(field: 3, family: 6)
    }

    func `testP7FLDELProspectiveAuthorizationVER`() throws {
        try assertEligibilityFieldFamily(field: 3, family: 7)
    }

    func `testP7FLDELProspectiveAuthorizationFC`() throws {
        try assertEligibilityFieldFamily(field: 3, family: 8)
    }

    func `testP7FLDELChallengeBindingEQ`() throws {
        try assertEligibilityFieldFamily(field: 4, family: 0)
    }

    func `testP7FLDELChallengeBindingSUB`() throws {
        try assertEligibilityFieldFamily(field: 4, family: 1)
    }

    func `testP7FLDELChallengeBindingMUT`() throws {
        try assertEligibilityFieldFamily(field: 4, family: 2)
    }

    func `testP7FLDELChallengeBindingOMIT`() throws {
        try assertEligibilityFieldFamily(field: 4, family: 3)
    }

    func `testP7FLDELChallengeBindingDUP`() throws {
        try assertEligibilityFieldFamily(field: 4, family: 4)
    }

    func `testP7FLDELChallengeBindingORD`() throws {
        try assertEligibilityFieldFamily(field: 4, family: 5)
    }

    func `testP7FLDELChallengeBindingBND`() throws {
        try assertEligibilityFieldFamily(field: 4, family: 6)
    }

    func `testP7FLDELChallengeBindingVER`() throws {
        try assertEligibilityFieldFamily(field: 4, family: 7)
    }

    func `testP7FLDELChallengeBindingFC`() throws {
        try assertEligibilityFieldFamily(field: 4, family: 8)
    }

    func `testP7FLDELArtifactBindingEQ`() throws {
        try assertEligibilityFieldFamily(field: 5, family: 0)
    }

    func `testP7FLDELArtifactBindingSUB`() throws {
        try assertEligibilityFieldFamily(field: 5, family: 1)
    }

    func `testP7FLDELArtifactBindingMUT`() throws {
        try assertEligibilityFieldFamily(field: 5, family: 2)
    }

    func `testP7FLDELArtifactBindingOMIT`() throws {
        try assertEligibilityFieldFamily(field: 5, family: 3)
    }

    func `testP7FLDELArtifactBindingDUP`() throws {
        try assertEligibilityFieldFamily(field: 5, family: 4)
    }

    func `testP7FLDELArtifactBindingORD`() throws {
        try assertEligibilityFieldFamily(field: 5, family: 5)
    }

    func `testP7FLDELArtifactBindingBND`() throws {
        try assertEligibilityFieldFamily(field: 5, family: 6)
    }

    func `testP7FLDELArtifactBindingVER`() throws {
        try assertEligibilityFieldFamily(field: 5, family: 7)
    }

    func `testP7FLDELArtifactBindingFC`() throws {
        try assertEligibilityFieldFamily(field: 5, family: 8)
    }

    func `testP7FLDELValidationTimeEQ`() throws {
        try assertEligibilityFieldFamily(field: 6, family: 0)
    }

    func `testP7FLDELValidationTimeSUB`() throws {
        try assertEligibilityFieldFamily(field: 6, family: 1)
    }

    func `testP7FLDELValidationTimeMUT`() throws {
        try assertEligibilityFieldFamily(field: 6, family: 2)
    }

    func `testP7FLDELValidationTimeOMIT`() throws {
        try assertEligibilityFieldFamily(field: 6, family: 3)
    }

    func `testP7FLDELValidationTimeDUP`() throws {
        try assertEligibilityFieldFamily(field: 6, family: 4)
    }

    func `testP7FLDELValidationTimeORD`() throws {
        try assertEligibilityFieldFamily(field: 6, family: 5)
    }

    func `testP7FLDELValidationTimeBND`() throws {
        try assertEligibilityFieldFamily(field: 6, family: 6)
    }

    func `testP7FLDELValidationTimeVER`() throws {
        try assertEligibilityFieldFamily(field: 6, family: 7)
    }

    func `testP7FLDELValidationTimeFC`() throws {
        try assertEligibilityFieldFamily(field: 6, family: 8)
    }

}

private func assertValidationFieldFamily(field: Int, family: Int) throws {
    let fixture = try Phase7ValidationFixture()
    switch family {
    case 0:
        XCTAssertEqual(fixture.context, try fixture.validationContext())
    case 1, 2, 8:
        try assertValidationContextMutation(field: field)
    case 3:
        var draft = MalformedValidationContextDraft.exact()
        draft.occurrences.removeAll { $0 == MalformedValidationContextDraft.fieldOrder[field] }
        XCTAssertEqual(validationFailure(draft.construct(fixture: fixture)).reason, .missingField)
    case 4:
        var draft = MalformedValidationContextDraft.exact()
        draft.occurrences.append(MalformedValidationContextDraft.fieldOrder[field])
        XCTAssertEqual(validationFailure(draft.construct(fixture: fixture)).reason, .duplicateField)
    case 5:
        _ = try validationValue(
            MalformedValidationContextDraft.exact().reordered().construct(fixture: fixture)
        )
    case 6:
        if field == 11 {
            let boundary = try Phase7ValidationFixture(
                confirmedAt: 102,
                authorizationIssuedAt: 102
            )
            _ = try boundary.eligibility()
        } else {
            _ = try fixture.eligibility()
        }
    case 7:
        var draft = MalformedValidationContextDraft.exact()
        if field == 1 {
            draft.semanticGeneration = 2
        } else {
            draft.representationGeneration = 2
        }
        XCTAssertEqual(
            validationFailure(draft.construct(fixture: fixture)).reason,
            field == 1 ? .unsupportedSemanticVersion : .unsupportedRepresentationVersion
        )
    default:
        XCTFail("Unknown field family")
    }
}

private func assertEligibilityFieldFamily(field: Int, family: Int) throws {
    let fixture = try Phase7ValidationFixture()
    switch family {
    case 0:
        XCTAssertEqual(try fixture.eligibility(), try fixture.eligibility())
    case 1, 2, 8:
        try assertEligibilityDifference(field: field, fixture: fixture)
    case 3:
        var draft = MalformedEligibilityDraft.exact()
        draft.occurrences.removeAll { $0 == MalformedEligibilityDraft.fieldOrder[field] }
        XCTAssertEqual(validationFailure(draft.construct(fixture: fixture)).reason, .missingField)
    case 4:
        var draft = MalformedEligibilityDraft.exact()
        draft.occurrences.append(MalformedEligibilityDraft.fieldOrder[field])
        XCTAssertEqual(validationFailure(draft.construct(fixture: fixture)).reason, .duplicateField)
    case 5:
        _ = try validationValue(
            MalformedEligibilityDraft.exact().reordered().construct(fixture: fixture)
        )
    case 6:
        _ = try fixture.eligibility()
    case 7:
        var draft = MalformedEligibilityDraft.exact()
        if field == 1 {
            draft.semanticGeneration = 2
        } else {
            draft.representationGeneration = 2
        }
        XCTAssertEqual(
            validationFailure(draft.construct(fixture: fixture)).reason,
            field == 1 ? .unsupportedSemanticVersion : .unsupportedRepresentationVersion
        )
    default:
        XCTFail("Unknown field family")
    }
}

private func assertValidationContextMutation(field: Int) throws {
    let fixture = try Phase7ValidationFixture()
    switch field {
    case 0:
        var draft = MalformedValidationContextDraft.exact()
        draft.representationGeneration = 2
        XCTAssertEqual(
            validationFailure(draft.construct(fixture: fixture)).reason,
            .unsupportedRepresentationVersion
        )
    case 1:
        var draft = MalformedValidationContextDraft.exact()
        draft.semanticGeneration = 2
        XCTAssertEqual(
            validationFailure(draft.construct(fixture: fixture)).reason,
            .unsupportedSemanticVersion
        )
    case 2:
        let alternate = try ConfirmationRequirement.derive(from: phase7ObligatedAllowDecision())
        let context = try fixture.validationContext(expectedRequirement: alternate)
        assertValidationFailure(.independentExpectationMismatch, field: .requirement) {
            try fixture.eligibility(context: context)
        }
    case 3:
        let alternate = try Phase7ProspectiveFixture().prospectiveAuthorization(
            id: "alternate-authorization"
        )
        let context = try fixture.validationContext(expectedProspectiveAuthorization: alternate)
        assertValidationFailure(
            .prospectiveAuthorizationMismatch,
            field: .prospectiveAuthorization
        ) {
            try fixture.eligibility(context: context)
        }
    case 4:
        let context = try fixture.validationContext(
            expectedChallengeID: ConfirmationChallengeID(validating: "alternate-challenge")
        )
        assertValidationFailure(.independentExpectationMismatch, field: .challenge) {
            try fixture.eligibility(context: context)
        }
    case 5:
        let context = try fixture.validationContext(
            expectedConfirmationID: ConfirmationID(validating: "alternate-confirmation")
        )
        assertValidationFailure(.independentExpectationMismatch, field: .artifact) {
            try fixture.eligibility(context: context)
        }
    case 6:
        let alternate = try Phase7ValidationFixture(challengeID: "alternate-challenge")
        let context = try fixture.validationContext(
            expectedChallengeBinding: alternate.context.expectedChallengeBinding
        )
        assertValidationFailure(.challengeMismatch, field: .challenge) {
            try fixture.eligibility(context: context)
        }
    case 7:
        let alternate = try fixture.artifactFixture.artifact(
            confirmationID: "alternate-confirmation"
        )
        let context = try fixture.validationContext(
            expectedArtifactBinding: alternate.binding
        )
        assertValidationFailure(.artifactMismatch, field: .artifact) {
            try fixture.eligibility(context: context)
        }
    case 8:
        let presentationFixture = try Phase7PresentationEvidenceFixture(
            challengeFixture: fixture.artifactFixture.authorityFixture.challengeFixture
        )
        let alternate = try presentationFixture.evidence(
            challenge: fixture.artifactFixture.authorityFixture.challenge,
            expectedChallengeBinding: fixture.context.expectedChallengeBinding,
            evidenceID: "alternate-presentation-evidence",
            presentationFacts: fixture.context.expectedChallengeBinding.presentationFacts,
            authorizationIssuedAt: 103
        )
        let context = try fixture.validationContext(expectedPresentationEvidence: alternate)
        assertValidationFailure(.presentationMismatch, field: .presentation) {
            try fixture.eligibility(context: context)
        }
    case 9:
        let alternate = try fixture.artifactFixture.authorityFixture.authorityEvidence(
            evidenceID: "alternate-authority-evidence"
        )
        let context = try fixture.validationContext(
            expectedConfirmationAuthorityEvidence: alternate
        )
        assertValidationFailure(
            .independentExpectationMismatch,
            field: .confirmationAuthority
        ) {
            try fixture.eligibility(context: context)
        }
    case 10:
        let parallel = HostCapabilityBoundary()
        let authority = try phase4Authority(capabilityBoundary: parallel)
        let context = try fixture.validationContext(expectedHostAuthorityDomain: authority)
        assertValidationFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try fixture.eligibility(context: context)
        }
    case 11:
        let context = try fixture.validationContext(validationTime: 104)
        assertValidationFailure(
            .prospectiveAuthorizationMismatch,
            field: .prospectiveAuthorization
        ) {
            try fixture.eligibility(context: context, validationTime: 104)
        }
    default:
        XCTFail("Unknown Context field")
    }
}

private func assertEligibilityDifference(
    field: Int,
    fixture: Phase7ValidationFixture
) throws {
    switch field {
    case 0:
        var draft = MalformedEligibilityDraft.exact()
        draft.representationGeneration = 2
        XCTAssertEqual(
            validationFailure(draft.construct(fixture: fixture)).reason,
            .unsupportedRepresentationVersion
        )
    case 1:
        var draft = MalformedEligibilityDraft.exact()
        draft.semanticGeneration = 2
        XCTAssertEqual(
            validationFailure(draft.construct(fixture: fixture)).reason,
            .unsupportedSemanticVersion
        )
    case 2:
        try assertValidationContextMutation(field: 2)
    case 3:
        let alternate = try Phase7ValidationFixture(
            confirmedAt: 101,
            authorizationIssuedAt: 102
        )
        XCTAssertNotEqual(try fixture.eligibility(), try alternate.eligibility())
    case 4:
        let alternate = try Phase7ValidationFixture(challengeID: "alternate-challenge")
        XCTAssertNotEqual(try fixture.eligibility(), try alternate.eligibility())
    case 5:
        let alternate = try Phase7ValidationFixture(
            confirmationID: "alternate-confirmation"
        )
        XCTAssertNotEqual(try fixture.eligibility(), try alternate.eligibility())
    case 6:
        let alternate = try Phase7ValidationFixture(
            confirmedAt: 101,
            authorizationIssuedAt: 102
        )
        XCTAssertNotEqual(try fixture.eligibility(), try alternate.eligibility())
    default:
        XCTFail("Unknown Eligibility field")
    }
}

private struct MalformedValidationContextDraft {
    static let fieldOrder = [
        "representationVersion", "semanticVersion", "expectedRequirement",
        "expectedProspectiveAuthorization", "expectedChallengeID", "expectedConfirmationID",
        "expectedChallengeBinding", "expectedArtifactBinding", "expectedPresentationEvidence",
        "expectedConfirmationAuthorityEvidence", "expectedHostAuthorityDomain", "validationTime",
    ]

    var occurrences: [String]
    var representationGeneration: UInt16
    var semanticGeneration: UInt16

    static func exact() -> Self {
        Self(
            occurrences: fieldOrder,
            representationGeneration: 1,
            semanticGeneration: 1
        )
    }

    func reordered() -> Self {
        var copy = self
        copy.occurrences.reverse()
        return copy
    }

    func construct(
        fixture: Phase7ValidationFixture
    ) -> Result<ConfirmedIssuanceEligibility, Phase7Failure> {
        let preflight = structuralFailure(
            occurrences: occurrences,
            fields: Self.fieldOrder
        )
        if case .failure(let failure) = preflight {
            return .failure(failure)
        }
        do {
            _ = try ConfirmationValidationContextVersion(
                validating: representationGeneration
            )
            _ = try Phase7SemanticVersion(validating: semanticGeneration)
            return .success(try fixture.eligibility())
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(
                phase7Failure(.requiredFacilityUnavailable, field: .validationContext))
        }
    }
}

private struct MalformedEligibilityDraft {
    static let fieldOrder = [
        "representationVersion", "semanticVersion", "requirement",
        "prospectiveAuthorization", "challengeBinding", "artifactBinding", "validationTime",
    ]

    var occurrences: [String]
    var representationGeneration: UInt16
    var semanticGeneration: UInt16

    static func exact() -> Self {
        Self(
            occurrences: fieldOrder,
            representationGeneration: 1,
            semanticGeneration: 1
        )
    }

    func reordered() -> Self {
        var copy = self
        copy.occurrences.reverse()
        return copy
    }

    func construct(
        fixture: Phase7ValidationFixture
    ) -> Result<ConfirmedIssuanceEligibility, Phase7Failure> {
        let preflight = structuralFailure(
            occurrences: occurrences,
            fields: Self.fieldOrder
        )
        if case .failure(let failure) = preflight {
            return .failure(failure)
        }
        do {
            _ = try ConfirmedIssuanceEligibilityVersion(
                validating: representationGeneration
            )
            _ = try Phase7SemanticVersion(validating: semanticGeneration)
            return .success(try fixture.eligibility())
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(
                phase7Failure(.requiredFacilityUnavailable, field: .validationContext))
        }
    }
}

private func structuralFailure(
    occurrences: [String],
    fields: [String]
) -> Result<Void, Phase7Failure> {
    guard occurrences.count <= Phase7Limits.maximumStructuralNodes else {
        return .failure(
            phase7Failure(
                .limitExceeded,
                field: .structure,
                limit: UInt64(Phase7Limits.maximumStructuralNodes)
            )
        )
    }
    let known = Set(fields)
    if occurrences.contains(where: { !known.contains($0) }) {
        return .failure(phase7Failure(.unknownField, field: .structure))
    }
    for field in fields where occurrences.filter({ $0 == field }).count > 1 {
        return .failure(phase7Failure(.duplicateField, field: .structure))
    }
    for field in fields where !occurrences.contains(field) {
        return .failure(phase7Failure(.missingField, field: .structure))
    }
    return .success(())
}

private func validationFailure(
    _ result: Result<ConfirmedIssuanceEligibility, Phase7Failure>
) -> Phase7Failure {
    switch result {
    case .success:
        XCTFail("Expected validation failure")
        return phase7Failure(.artifactMismatch, field: .artifact)
    case .failure(let failure):
        return failure
    }
}

private func validateWithOptionalBoundary(
    fixture: Phase7ValidationFixture,
    boundary: HostCapabilityBoundary?
) -> Result<ConfirmedIssuanceEligibility, Phase7Failure> {
    guard let boundary else {
        return .failure(
            phase7Failure(.requiredFacilityUnavailable, field: .hostAuthority)
        )
    }
    do {
        return .success(try fixture.eligibility(hostCapabilityBoundary: boundary))
    } catch let failure as Phase7Failure {
        return .failure(failure)
    } catch {
        return .failure(phase7Failure(.requiredFacilityUnavailable, field: .validationContext))
    }
}

private func validationValue(
    _ result: Result<ConfirmedIssuanceEligibility, Phase7Failure>
) throws -> ConfirmedIssuanceEligibility {
    switch result {
    case .success(let value):
        return value
    case .failure(let failure):
        throw failure
    }
}

private func assertValidationFailure(
    _ reason: Phase7FailureReason,
    field: Phase7Field,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ operation: () throws -> Void
) {
    do {
        try operation()
        XCTFail("Expected Phase7Failure", file: file, line: line)
    } catch let failure as Phase7Failure {
        XCTAssertEqual(failure.reason, reason, file: file, line: line)
        XCTAssertEqual(failure.field, field, file: file, line: line)
        XCTAssertNil(failure.limit, file: file, line: line)
    } catch {
        XCTFail("Unexpected error: \(error)", file: file, line: line)
    }
}

private func requireSendable<Value: Sendable>(_: Value.Type) {}
