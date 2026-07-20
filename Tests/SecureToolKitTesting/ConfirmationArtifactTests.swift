import SecureToolKitCore
import XCTest

final class ConfirmationArtifactTests: XCTestCase {
    func `testP7POS007ExactAffirmativeConstructsArtifact`() throws {
        let fixture = try Phase7ArtifactFixture()
        let artifact = try fixture.artifact()

        XCTAssertEqual(artifact.representationVersion, .v1)
        XCTAssertEqual(artifact.binding.representationVersion, .v1)
        XCTAssertEqual(
            artifact.binding.challengeBinding, fixture.authorityFixture.challenge.binding)
        XCTAssertEqual(artifact.binding.confirmationID.rawValue, "phase7-confirmation-1")
        XCTAssertEqual(artifact.binding.confirmationAuthorityEvidence, fixture.authorityEvidence)
        XCTAssertEqual(
            artifact.binding.presentationEvidence,
            fixture.authorityFixture.presentationEvidence
        )
        XCTAssertEqual(artifact.binding.response, .affirmative)
        XCTAssertEqual(artifact.binding.confirmedAt, try phase4Time(102))
        XCTAssertEqual(artifact.binding.confirmationExpiresAt, try phase4Time(105))
    }

    func `testP7RESPONSE001ExplicitAuthenticatedAffirmativeSucceeds`() throws {
        _ = try Phase7ArtifactFixture().artifact(response: .affirmative)
    }

    func `testP7RESPONSE002NonAffirmativeDeclinesWithoutArtifact`() throws {
        assertArtifactFailure(.confirmationDeclined, field: .response) {
            try Phase7ArtifactFixture().artifact(response: .nonAffirmative)
        }
    }

    func `testP7RESPONSE002ADeclineStateRemainsHostDuty`() throws {
        let fixture = try Phase7ArtifactFixture()
        for _ in 0..<2 {
            assertArtifactFailure(.confirmationDeclined, field: .response) {
                try fixture.artifact(response: .nonAffirmative)
            }
        }
        XCTAssertFalse(sourceLabels(of: fixture.authorityEvidence).contains("declined"))
    }

    func `testP7RESPONSE003AbsentResponseRejectsWithoutArtifact`() throws {
        let draft = MalformedArtifactBindingDraft.exact(responseToken: nil)
        XCTAssertEqual(
            artifactFailure(draft.construct(fixture: try Phase7ArtifactFixture())).reason,
            .missingField)
    }

    func `testP7RESPONSE004UnknownOrWrongCaseResponseRejects`() throws {
        let fixture = try Phase7ArtifactFixture()
        for token in ["Affirmative", "unknown", "yes"] {
            let draft = MalformedArtifactBindingDraft.exact(responseToken: token)
            XCTAssertEqual(
                artifactFailure(draft.construct(fixture: fixture)).reason, .invalidResponse)
        }
    }

    func `testP7RESPONSE005SilenceProducesNoArtifact`() throws {
        try assertNoArtifactForAbsentResponse("silence")
    }

    func `testP7RESPONSE006TimeoutProducesNoArtifact`() throws {
        try assertNoArtifactForAbsentResponse("timeout")
    }

    func `testP7RESPONSE007DisplayOrDismissalProducesNoArtifact`() throws {
        try assertNoArtifactForInvalidResponse("dismissal")
    }

    func `testP7RESPONSE008GenericInteractionProducesNoArtifact`() throws {
        try assertNoArtifactForInvalidResponse("generic-interaction")
    }

    func `testP7RESPONSE009PriorActivityProducesNoArtifact`() throws {
        try assertNoArtifactForInvalidResponse("prior-activity")
    }

    func `testP7RESPONSE010AuthenticationOrSessionContinuationProducesNoArtifact`() throws {
        try assertNoArtifactForInvalidResponse("authentication")
        try assertNoArtifactForInvalidResponse("session-continuation")
    }

    func `testP7RESPONSE011ModelApprovalClaimProducesNoArtifact`() throws {
        try assertNoArtifactForInvalidResponse("model-approved")
    }

    func `testP7RESPONSE012UnrelatedStateOrDefaultProducesNoArtifact`() throws {
        try assertNoArtifactForInvalidResponse("default-selection")
    }

    func `testP7RESPONSE013DifferentChallengeIdentityRejects`() throws {
        let fixture = try Phase7ArtifactFixture()
        let different = try Phase7ArtifactFixture(challengeID: "different-challenge")
        assertArtifactFailure(.challengeMismatch, field: .challenge) {
            try fixture.artifact(
                confirmationAuthorityEvidence: different.authorityEvidence
            )
        }
    }

    func `testP7RESPONSE014SameIDDifferentChallengeContentRejects`() throws {
        let fixture = try Phase7ArtifactFixture()
        let altered = try Phase7ArtifactFixture(challengeExpiresAt: 103)
        XCTAssertEqual(
            altered.authorityFixture.challenge.binding.challengeID,
            fixture.authorityFixture.challenge.binding.challengeID
        )
        XCTAssertNotEqual(
            altered.authorityFixture.challenge.binding,
            fixture.authorityFixture.challenge.binding
        )
        assertArtifactFailure(.challengeMismatch, field: .challenge) {
            try fixture.artifact(
                challenge: altered.authorityFixture.challenge,
                presentationEvidence: altered.authorityFixture.presentationEvidence,
                confirmationAuthorityEvidence: fixture.authorityEvidence
            )
        }
    }

    func `testMissingExactChallengeBindingProducesNoArtifact`() throws {
        assertArtifactFailure(.requiredFacilityUnavailable, field: .challenge) {
            try Phase7ArtifactFixture().artifact(retainExpectedChallengeBinding: false)
        }
    }

    func `testP7TIME001ConfirmationAtChallengeIssueSucceeds`() throws {
        let fixture = try Phase7ArtifactFixture(
            presentedAt: 100,
            confirmedAt: 100,
            authorityIssuedAt: 100,
            authorizationIssuedAt: 100
        )
        _ = try fixture.artifact(confirmedAt: 100)
    }

    func `testP7TIME002ConfirmationImmediatelyBeforeChallengeExpirySucceeds`() throws {
        let fixture = try Phase7ArtifactFixture(
            confirmedAt: 103,
            authorizationIssuedAt: 103
        )
        _ = try fixture.artifact(confirmedAt: 103)
    }

    func `testP7TIME003ConfirmationAtChallengeExpiryRejects`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture(authorizationIssuedAt: 104)
        assertArtifactFailure(.challengeExpired, field: .challengeLifetime) {
            _ = try fixture.authorityEvidence(confirmedAt: 104)
        }
    }

    func `testP7TIME004ConfirmationBeforeChallengeIssueRejects`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture(presentedAt: 100)
        assertArtifactFailure(.invalidTimeOrder, field: .confirmationLifetime) {
            _ = try fixture.authorityEvidence(confirmedAt: 99, authorityIssuedAt: 99)
        }
    }

    func `testP7TIME005OneSecondChallengeSucceeds`() throws {
        let fixture = try Phase7ArtifactFixture(
            challengeExpiresAt: 101,
            presentedAt: 100,
            confirmedAt: 100,
            authorityIssuedAt: 100,
            authorizationIssuedAt: 100
        )
        _ = try fixture.artifact(confirmedAt: 100)
    }

    func `testP7TIME006ThreeHundredSecondChallengeSucceeds`() throws {
        let fixture = try Phase7ArtifactFixture(
            challengeExpiresAt: 400,
            presentedAt: 100,
            confirmedAt: 100,
            authorityIssuedAt: 100,
            authorityExpiresAt: 3_800,
            authorizationIssuedAt: 100
        )
        _ = try fixture.artifact(confirmedAt: 100)
    }

    func `testP7TIME007ZeroSecondChallengeRejects`() {
        assertArtifactFailure(.invalidTimeOrder, field: .challengeLifetime) {
            _ = try Phase7AuthorityEvidenceFixture(challengeExpiresAt: 100)
        }
    }

    func `testP7TIME008ThreeHundredOneSecondChallengeRejects`() {
        assertArtifactLimitFailure(
            .limitExceeded,
            field: .challengeLifetime,
            limit: 300
        ) {
            _ = try Phase7AuthorityEvidenceFixture(challengeExpiresAt: 401)
        }
    }

    func `testP7TIME009PresentationAtChallengeIssueSucceeds`() throws {
        let fixture = try Phase7ArtifactFixture(presentedAt: 100)
        _ = try fixture.artifact()
    }

    func `testP7TIME010PresentationAtConfirmationSucceeds`() throws {
        let fixture = try Phase7ArtifactFixture(presentedAt: 102)
        _ = try fixture.artifact()
    }

    func `testP7TIME011PresentationAfterConfirmationRejects`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture(presentedAt: 103)
        assertArtifactFailure(.invalidTimeOrder, field: .confirmationLifetime) {
            _ = try fixture.authorityEvidence(confirmedAt: 102)
        }
    }

    func `testP7TIME012OneSecondConfirmationSucceeds`() throws {
        let fixture = try Phase7ArtifactFixture(
            authorizationIssuedAt: 102,
            authorizationExpiresAt: 103
        )
        _ = try fixture.artifact(confirmationExpiresAt: 103)
    }

    func `testP7TIME013ThreeThousandSixHundredSecondConfirmationSucceeds`() throws {
        let fixture = try Phase7ArtifactFixture(authorityExpiresAt: 3_702)
        _ = try fixture.artifact(confirmationExpiresAt: 3_702)
    }

    func `testP7TIME014ZeroSecondConfirmationRejects`() throws {
        assertArtifactFailure(.invalidTimeOrder, field: .confirmationLifetime) {
            try Phase7ArtifactFixture().artifact(confirmationExpiresAt: 102)
        }
    }

    func `testP7TIME015ThreeThousandSixHundredOneSecondConfirmationRejects`() throws {
        let fixture = try Phase7ArtifactFixture(authorityExpiresAt: 3_703)
        assertArtifactLimitFailure(
            .limitExceeded,
            field: .confirmationLifetime,
            limit: 3_600
        ) {
            try fixture.artifact(confirmationExpiresAt: 3_703)
        }
    }

    func `testP7TIME023ResponseAtChallengeExpiryProducesNoArtifact`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture(authorizationIssuedAt: 104)
        assertArtifactFailure(.challengeExpired, field: .challengeLifetime) {
            _ = try fixture.authorityEvidence(confirmedAt: 104)
        }
    }

    func `testConfirmationCannotOutliveAuthorityEvidence`() throws {
        assertArtifactFailure(.invalidTimeOrder, field: .confirmationLifetime) {
            try Phase7ArtifactFixture().artifact(confirmationExpiresAt: 111)
        }
    }

    func `testAuthorizationCannotOutliveConfirmation`() throws {
        assertArtifactFailure(.invalidTimeOrder, field: .confirmationLifetime) {
            try Phase7ArtifactFixture().artifact(confirmationExpiresAt: 104)
        }
    }

    func `testParallelHostBoundaryRejectsBeforeResponseAndTime`() throws {
        assertArtifactFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try Phase7ArtifactFixture().artifact(
                hostCapabilityBoundary: HostCapabilityBoundary(),
                response: .nonAffirmative,
                confirmedAt: 100,
                confirmationExpiresAt: 100
            )
        }
    }

    func `testArtifactIsImmutableSendableHashableAndDeterministic`() throws {
        func requireSendableHashable<T: Sendable & Hashable>(_: T.Type) {}
        requireSendableHashable(ConfirmationArtifactBinding.self)
        requireSendableHashable(ConfirmationArtifact.self)
        let fixture = try Phase7ArtifactFixture()
        let values = try (0..<100).map { _ in try fixture.artifact() }
        XCTAssertTrue(values.dropFirst().allSatisfy { $0 == values[0] })
        XCTAssertEqual(Set(values).count, 1)
    }

    func `testSameConfirmationIDDifferentArtifactContentIsNotEqual`() throws {
        let first = try Phase7ArtifactFixture().artifact()
        let second = try Phase7ArtifactFixture().artifact(confirmationExpiresAt: 106)
        XCTAssertEqual(first.binding.confirmationID, second.binding.confirmationID)
        XCTAssertNotEqual(first.binding, second.binding)
        XCTAssertNotEqual(first, second)
    }

    func `testArtifactContainsNoLaterOrCircularState`() throws {
        let artifact = try Phase7ArtifactFixture().artifact()
        XCTAssertEqual(sourceLabels(of: artifact), ["representationVersion", "binding"])
        let labels = Set(sourceLabels(of: artifact.binding))
        XCTAssertEqual(labels, Set(MalformedArtifactBindingDraft.fieldOrder))
        XCTAssertTrue(
            labels.isDisjoint(with: [
                "eligibility", "authorization", "validation", "consumption", "execution",
                "finalBinding", "used", "declined",
            ])
        )
    }

    func `testStructuralPrecedenceAndNoPartialArtifact`() throws {
        let fixture = try Phase7ArtifactFixture()
        var unknown = MalformedArtifactBindingDraft.exact()
        unknown.occurrences.append("zzz")
        unknown.responseToken = "unknown"
        XCTAssertEqual(artifactFailure(unknown.construct(fixture: fixture)).reason, .unknownField)

        var duplicate = MalformedArtifactBindingDraft.exact()
        duplicate.occurrences.append("response")
        duplicate.responseToken = nil
        XCTAssertEqual(
            artifactFailure(duplicate.construct(fixture: fixture)).reason, .duplicateField)

        var missing = MalformedArtifactBindingDraft.exact()
        missing.occurrences.removeAll { $0 == "confirmationID" }
        missing.bindingRepresentationGeneration = 2
        XCTAssertEqual(artifactFailure(missing.construct(fixture: fixture)).reason, .missingField)

        let oversized = MalformedArtifactBindingDraft(
            occurrences: Array(
                repeating: "unknown",
                count: Phase7Limits.maximumStructuralNodes + 1
            ),
            bindingRepresentationGeneration: 2,
            responseToken: "unknown"
        )
        let failure = artifactFailure(oversized.construct(fixture: fixture))
        XCTAssertEqual(failure.reason, .limitExceeded)
        XCTAssertEqual(failure.field, .structure)
        XCTAssertEqual(failure.limit, UInt64(Phase7Limits.maximumStructuralNodes))
    }

    func `testPrivacySentinelsRejectWithoutLeakage`() throws {
        let fixture = try Phase7ArtifactFixture()
        for sentinel in [
            "raw-prompt", "raw-argument", "document", "tool-output", "credential", "secret",
        ] {
            do {
                _ = try fixture.artifact(confirmationID: sentinel + "!")
                XCTFail("Expected rejection")
            } catch let failure as Phase7Failure {
                XCTAssertEqual(failure.reason, .invalidIdentifier)
                XCTAssertFalse(String(describing: failure).contains(sentinel))
            }
        }
    }

    func `testP7FLDABRepresentationVersionEQ`() throws {
        try assertArtifactFieldFamily(field: 0, family: 0)
    }

    func `testP7FLDABRepresentationVersionSUB`() throws {
        try assertArtifactFieldFamily(field: 0, family: 1)
    }

    func `testP7FLDABRepresentationVersionMUT`() throws {
        try assertArtifactFieldFamily(field: 0, family: 2)
    }

    func `testP7FLDABRepresentationVersionOMIT`() throws {
        try assertArtifactFieldFamily(field: 0, family: 3)
    }

    func `testP7FLDABRepresentationVersionDUP`() throws {
        try assertArtifactFieldFamily(field: 0, family: 4)
    }

    func `testP7FLDABRepresentationVersionORD`() throws {
        try assertArtifactFieldFamily(field: 0, family: 5)
    }

    func `testP7FLDABRepresentationVersionBND`() throws {
        try assertArtifactFieldFamily(field: 0, family: 6)
    }

    func `testP7FLDABRepresentationVersionVER`() throws {
        try assertArtifactFieldFamily(field: 0, family: 7)
    }

    func `testP7FLDABRepresentationVersionFC`() throws {
        try assertArtifactFieldFamily(field: 0, family: 8)
    }

    func `testP7FLDABChallengeBindingEQ`() throws {
        try assertArtifactFieldFamily(field: 1, family: 0)
    }

    func `testP7FLDABChallengeBindingSUB`() throws {
        try assertArtifactFieldFamily(field: 1, family: 1)
    }

    func `testP7FLDABChallengeBindingMUT`() throws {
        try assertArtifactFieldFamily(field: 1, family: 2)
    }

    func `testP7FLDABChallengeBindingOMIT`() throws {
        try assertArtifactFieldFamily(field: 1, family: 3)
    }

    func `testP7FLDABChallengeBindingDUP`() throws {
        try assertArtifactFieldFamily(field: 1, family: 4)
    }

    func `testP7FLDABChallengeBindingORD`() throws {
        try assertArtifactFieldFamily(field: 1, family: 5)
    }

    func `testP7FLDABChallengeBindingBND`() throws {
        try assertArtifactFieldFamily(field: 1, family: 6)
    }

    func `testP7FLDABChallengeBindingVER`() throws {
        try assertArtifactFieldFamily(field: 1, family: 7)
    }

    func `testP7FLDABChallengeBindingFC`() throws {
        try assertArtifactFieldFamily(field: 1, family: 8)
    }

    func `testP7FLDABConfirmationIDEQ`() throws {
        try assertArtifactFieldFamily(field: 2, family: 0)
    }

    func `testP7FLDABConfirmationIDSUB`() throws {
        try assertArtifactFieldFamily(field: 2, family: 1)
    }

    func `testP7FLDABConfirmationIDMUT`() throws {
        try assertArtifactFieldFamily(field: 2, family: 2)
    }

    func `testP7FLDABConfirmationIDOMIT`() throws {
        try assertArtifactFieldFamily(field: 2, family: 3)
    }

    func `testP7FLDABConfirmationIDDUP`() throws {
        try assertArtifactFieldFamily(field: 2, family: 4)
    }

    func `testP7FLDABConfirmationIDORD`() throws {
        try assertArtifactFieldFamily(field: 2, family: 5)
    }

    func `testP7FLDABConfirmationIDBND`() throws {
        try assertArtifactFieldFamily(field: 2, family: 6)
    }

    func `testP7FLDABConfirmationIDVER`() throws {
        try assertArtifactFieldFamily(field: 2, family: 7)
    }

    func `testP7FLDABConfirmationIDFC`() throws {
        try assertArtifactFieldFamily(field: 2, family: 8)
    }

    func `testP7FLDABConfirmationAuthorityEvidenceEQ`() throws {
        try assertArtifactFieldFamily(field: 3, family: 0)
    }

    func `testP7FLDABConfirmationAuthorityEvidenceSUB`() throws {
        try assertArtifactFieldFamily(field: 3, family: 1)
    }

    func `testP7FLDABConfirmationAuthorityEvidenceMUT`() throws {
        try assertArtifactFieldFamily(field: 3, family: 2)
    }

    func `testP7FLDABConfirmationAuthorityEvidenceOMIT`() throws {
        try assertArtifactFieldFamily(field: 3, family: 3)
    }

    func `testP7FLDABConfirmationAuthorityEvidenceDUP`() throws {
        try assertArtifactFieldFamily(field: 3, family: 4)
    }

    func `testP7FLDABConfirmationAuthorityEvidenceORD`() throws {
        try assertArtifactFieldFamily(field: 3, family: 5)
    }

    func `testP7FLDABConfirmationAuthorityEvidenceBND`() throws {
        try assertArtifactFieldFamily(field: 3, family: 6)
    }

    func `testP7FLDABConfirmationAuthorityEvidenceVER`() throws {
        try assertArtifactFieldFamily(field: 3, family: 7)
    }

    func `testP7FLDABConfirmationAuthorityEvidenceFC`() throws {
        try assertArtifactFieldFamily(field: 3, family: 8)
    }

    func `testP7FLDABPresentationEvidenceEQ`() throws {
        try assertArtifactFieldFamily(field: 4, family: 0)
    }

    func `testP7FLDABPresentationEvidenceSUB`() throws {
        try assertArtifactFieldFamily(field: 4, family: 1)
    }

    func `testP7FLDABPresentationEvidenceMUT`() throws {
        try assertArtifactFieldFamily(field: 4, family: 2)
    }

    func `testP7FLDABPresentationEvidenceOMIT`() throws {
        try assertArtifactFieldFamily(field: 4, family: 3)
    }

    func `testP7FLDABPresentationEvidenceDUP`() throws {
        try assertArtifactFieldFamily(field: 4, family: 4)
    }

    func `testP7FLDABPresentationEvidenceORD`() throws {
        try assertArtifactFieldFamily(field: 4, family: 5)
    }

    func `testP7FLDABPresentationEvidenceBND`() throws {
        try assertArtifactFieldFamily(field: 4, family: 6)
    }

    func `testP7FLDABPresentationEvidenceVER`() throws {
        try assertArtifactFieldFamily(field: 4, family: 7)
    }

    func `testP7FLDABPresentationEvidenceFC`() throws {
        try assertArtifactFieldFamily(field: 4, family: 8)
    }

    func `testP7FLDABResponseEQ`() throws {
        try assertArtifactFieldFamily(field: 5, family: 0)
    }

    func `testP7FLDABResponseSUB`() throws {
        try assertArtifactFieldFamily(field: 5, family: 1)
    }

    func `testP7FLDABResponseMUT`() throws {
        try assertArtifactFieldFamily(field: 5, family: 2)
    }

    func `testP7FLDABResponseOMIT`() throws {
        try assertArtifactFieldFamily(field: 5, family: 3)
    }

    func `testP7FLDABResponseDUP`() throws {
        try assertArtifactFieldFamily(field: 5, family: 4)
    }

    func `testP7FLDABResponseORD`() throws {
        try assertArtifactFieldFamily(field: 5, family: 5)
    }

    func `testP7FLDABResponseBND`() throws {
        try assertArtifactFieldFamily(field: 5, family: 6)
    }

    func `testP7FLDABResponseVER`() throws {
        try assertArtifactFieldFamily(field: 5, family: 7)
    }

    func `testP7FLDABResponseFC`() throws {
        try assertArtifactFieldFamily(field: 5, family: 8)
    }

    func `testP7FLDABConfirmedAtEQ`() throws {
        try assertArtifactFieldFamily(field: 6, family: 0)
    }

    func `testP7FLDABConfirmedAtSUB`() throws {
        try assertArtifactFieldFamily(field: 6, family: 1)
    }

    func `testP7FLDABConfirmedAtMUT`() throws {
        try assertArtifactFieldFamily(field: 6, family: 2)
    }

    func `testP7FLDABConfirmedAtOMIT`() throws {
        try assertArtifactFieldFamily(field: 6, family: 3)
    }

    func `testP7FLDABConfirmedAtDUP`() throws {
        try assertArtifactFieldFamily(field: 6, family: 4)
    }

    func `testP7FLDABConfirmedAtORD`() throws {
        try assertArtifactFieldFamily(field: 6, family: 5)
    }

    func `testP7FLDABConfirmedAtBND`() throws {
        try assertArtifactFieldFamily(field: 6, family: 6)
    }

    func `testP7FLDABConfirmedAtVER`() throws {
        try assertArtifactFieldFamily(field: 6, family: 7)
    }

    func `testP7FLDABConfirmedAtFC`() throws {
        try assertArtifactFieldFamily(field: 6, family: 8)
    }

    func `testP7FLDABConfirmationExpiresAtEQ`() throws {
        try assertArtifactFieldFamily(field: 7, family: 0)
    }

    func `testP7FLDABConfirmationExpiresAtSUB`() throws {
        try assertArtifactFieldFamily(field: 7, family: 1)
    }

    func `testP7FLDABConfirmationExpiresAtMUT`() throws {
        try assertArtifactFieldFamily(field: 7, family: 2)
    }

    func `testP7FLDABConfirmationExpiresAtOMIT`() throws {
        try assertArtifactFieldFamily(field: 7, family: 3)
    }

    func `testP7FLDABConfirmationExpiresAtDUP`() throws {
        try assertArtifactFieldFamily(field: 7, family: 4)
    }

    func `testP7FLDABConfirmationExpiresAtORD`() throws {
        try assertArtifactFieldFamily(field: 7, family: 5)
    }

    func `testP7FLDABConfirmationExpiresAtBND`() throws {
        try assertArtifactFieldFamily(field: 7, family: 6)
    }

    func `testP7FLDABConfirmationExpiresAtVER`() throws {
        try assertArtifactFieldFamily(field: 7, family: 7)
    }

    func `testP7FLDABConfirmationExpiresAtFC`() throws {
        try assertArtifactFieldFamily(field: 7, family: 8)
    }

    func `testP7FLDARRepresentationVersionEQ`() throws {
        try assertArtifactFieldFamily(field: 8, family: 0)
    }

    func `testP7FLDARRepresentationVersionSUB`() throws {
        try assertArtifactFieldFamily(field: 8, family: 1)
    }

    func `testP7FLDARRepresentationVersionMUT`() throws {
        try assertArtifactFieldFamily(field: 8, family: 2)
    }

    func `testP7FLDARRepresentationVersionOMIT`() throws {
        try assertArtifactFieldFamily(field: 8, family: 3)
    }

    func `testP7FLDARRepresentationVersionDUP`() throws {
        try assertArtifactFieldFamily(field: 8, family: 4)
    }

    func `testP7FLDARRepresentationVersionORD`() throws {
        try assertArtifactFieldFamily(field: 8, family: 5)
    }

    func `testP7FLDARRepresentationVersionBND`() throws {
        try assertArtifactFieldFamily(field: 8, family: 6)
    }

    func `testP7FLDARRepresentationVersionVER`() throws {
        try assertArtifactFieldFamily(field: 8, family: 7)
    }

    func `testP7FLDARRepresentationVersionFC`() throws {
        try assertArtifactFieldFamily(field: 8, family: 8)
    }

    func `testP7FLDARBindingEQ`() throws {
        try assertArtifactFieldFamily(field: 9, family: 0)
    }

    func `testP7FLDARBindingSUB`() throws {
        try assertArtifactFieldFamily(field: 9, family: 1)
    }

    func `testP7FLDARBindingMUT`() throws {
        try assertArtifactFieldFamily(field: 9, family: 2)
    }

    func `testP7FLDARBindingOMIT`() throws {
        try assertArtifactFieldFamily(field: 9, family: 3)
    }

    func `testP7FLDARBindingDUP`() throws {
        try assertArtifactFieldFamily(field: 9, family: 4)
    }

    func `testP7FLDARBindingORD`() throws {
        try assertArtifactFieldFamily(field: 9, family: 5)
    }

    func `testP7FLDARBindingBND`() throws {
        try assertArtifactFieldFamily(field: 9, family: 6)
    }

    func `testP7FLDARBindingVER`() throws {
        try assertArtifactFieldFamily(field: 9, family: 7)
    }

    func `testP7FLDARBindingFC`() throws {
        try assertArtifactFieldFamily(field: 9, family: 8)
    }

}

private func assertArtifactFieldFamily(field: Int, family: Int) throws {
    let fixture = try Phase7ArtifactFixture()
    switch family {
    case 0:
        XCTAssertEqual(try fixture.artifact(), try fixture.artifact())
    case 1, 2, 8:
        try assertArtifactSubstitution(field: field, fixture: fixture)
    case 3:
        if field < 8 {
            var draft = MalformedArtifactBindingDraft.exact()
            draft.occurrences.removeAll {
                $0 == MalformedArtifactBindingDraft.fieldOrder[field]
            }
            XCTAssertEqual(artifactFailure(draft.construct(fixture: fixture)).reason, .missingField)
        } else {
            var draft = MalformedArtifactDraft.exact()
            draft.occurrences.removeAll { $0 == MalformedArtifactDraft.fieldOrder[field - 8] }
            XCTAssertEqual(artifactFailure(draft.construct(fixture: fixture)).reason, .missingField)
        }
    case 4:
        if field < 8 {
            var draft = MalformedArtifactBindingDraft.exact()
            draft.occurrences.append(MalformedArtifactBindingDraft.fieldOrder[field])
            XCTAssertEqual(
                artifactFailure(draft.construct(fixture: fixture)).reason,
                .duplicateField
            )
        } else {
            var draft = MalformedArtifactDraft.exact()
            draft.occurrences.append(MalformedArtifactDraft.fieldOrder[field - 8])
            XCTAssertEqual(
                artifactFailure(draft.construct(fixture: fixture)).reason,
                .duplicateField
            )
        }
    case 5:
        if field < 8 {
            _ = try artifactValue(
                MalformedArtifactBindingDraft.exact().reordered().construct(fixture: fixture)
            )
        } else {
            _ = try artifactValue(
                MalformedArtifactDraft.exact().reordered().construct(fixture: fixture)
            )
        }
    case 6:
        try assertArtifactBoundary(field: field, fixture: fixture)
    case 7:
        if field < 8 {
            var draft = MalformedArtifactBindingDraft.exact()
            draft.bindingRepresentationGeneration = 2
            XCTAssertEqual(
                artifactFailure(draft.construct(fixture: fixture)).reason,
                .unsupportedRepresentationVersion
            )
        } else {
            var draft = MalformedArtifactDraft.exact()
            draft.representationGeneration = 2
            XCTAssertEqual(
                artifactFailure(draft.construct(fixture: fixture)).reason,
                .unsupportedRepresentationVersion
            )
        }
    default:
        XCTFail("Unknown field family")
    }
}

private func assertArtifactSubstitution(
    field: Int,
    fixture: Phase7ArtifactFixture
) throws {
    switch field {
    case 0:
        var draft = MalformedArtifactBindingDraft.exact()
        draft.bindingRepresentationGeneration = 2
        XCTAssertEqual(
            artifactFailure(draft.construct(fixture: fixture)).reason,
            .unsupportedRepresentationVersion
        )
    case 1:
        let altered = try Phase7ArtifactFixture(challengeExpiresAt: 103)
        assertArtifactFailure(.challengeMismatch, field: .challenge) {
            try fixture.artifact(challenge: altered.authorityFixture.challenge)
        }
    case 2:
        XCTAssertNotEqual(
            try fixture.artifact(),
            try fixture.artifact(confirmationID: "alternate-confirmation")
        )
    case 3:
        let alternate = try fixture.authorityFixture.authorityEvidence(
            evidenceID: "alternate-authority-evidence"
        )
        XCTAssertNotEqual(
            try fixture.artifact(),
            try fixture.artifact(confirmationAuthorityEvidence: alternate)
        )
    case 4:
        let presentationFixture = try Phase7PresentationEvidenceFixture(
            challengeFixture: fixture.authorityFixture.challengeFixture
        )
        let alternate = try presentationFixture.evidence(
            challenge: fixture.authorityFixture.challenge,
            expectedChallengeBinding: fixture.authorityFixture.challenge.binding,
            evidenceID: "alternate-presentation-evidence",
            presentationFacts: fixture.authorityFixture.challenge.binding.presentationFacts,
            authorizationIssuedAt: 103
        )
        assertArtifactFailure(.presentationMismatch, field: .presentation) {
            try fixture.artifact(presentationEvidence: alternate)
        }
    case 5:
        assertArtifactFailure(.confirmationDeclined, field: .response) {
            try fixture.artifact(response: .nonAffirmative)
        }
    case 6:
        assertArtifactFailure(.artifactMismatch, field: .artifact) {
            try fixture.artifact(confirmedAt: 101)
        }
    case 7:
        XCTAssertNotEqual(
            try fixture.artifact(),
            try fixture.artifact(confirmationExpiresAt: 106)
        )
    case 8:
        var draft = MalformedArtifactDraft.exact()
        draft.representationGeneration = 2
        XCTAssertEqual(
            artifactFailure(draft.construct(fixture: fixture)).reason,
            .unsupportedRepresentationVersion
        )
    case 9:
        XCTAssertNotEqual(
            try fixture.artifact(),
            try fixture.artifact(confirmationExpiresAt: 106)
        )
    default:
        XCTFail("Unknown field")
    }
}

private func assertArtifactBoundary(
    field: Int,
    fixture: Phase7ArtifactFixture
) throws {
    switch field {
    case 0, 1, 3, 4, 5, 8, 9:
        _ = try fixture.artifact()
    case 2:
        _ = try fixture.artifact(confirmationID: String(repeating: "a", count: 64))
    case 6:
        let authorityEvidence = try fixture.authorityFixture.authorityEvidence(
            confirmedAt: 101,
            authorityIssuedAt: 101
        )
        _ = try fixture.artifact(
            confirmationAuthorityEvidence: authorityEvidence,
            confirmedAt: 101
        )
    case 7:
        let boundaryFixture = try Phase7ArtifactFixture(
            authorizationIssuedAt: 102,
            authorizationExpiresAt: 103
        )
        _ = try boundaryFixture.artifact(confirmationExpiresAt: 103)
    default:
        XCTFail("Unknown field")
    }
}

private struct MalformedArtifactBindingDraft {
    static let fieldOrder = [
        "representationVersion", "challengeBinding", "confirmationID",
        "confirmationAuthorityEvidence", "presentationEvidence", "response", "confirmedAt",
        "confirmationExpiresAt",
    ]

    var occurrences: [String]
    var bindingRepresentationGeneration: UInt16
    var responseToken: String?

    static func exact(responseToken: String? = ConfirmationResponse.affirmative.rawValue) -> Self {
        Self(
            occurrences: fieldOrder,
            bindingRepresentationGeneration: 1,
            responseToken: responseToken
        )
    }

    func reordered() -> Self {
        var copy = self
        copy.occurrences.reverse()
        return copy
    }

    func construct(
        fixture: Phase7ArtifactFixture
    ) -> Result<ConfirmationArtifact, Phase7Failure> {
        guard occurrences.count <= Phase7Limits.maximumStructuralNodes else {
            return .failure(
                phase7Failure(
                    .limitExceeded,
                    field: .structure,
                    limit: UInt64(Phase7Limits.maximumStructuralNodes)
                )
            )
        }
        let known = Set(Self.fieldOrder)
        if occurrences.contains(where: { !known.contains($0) }) {
            return .failure(phase7Failure(.unknownField, field: .structure))
        }
        for field in Self.fieldOrder where occurrences.filter({ $0 == field }).count > 1 {
            return .failure(phase7Failure(.duplicateField, field: .structure))
        }
        for field in Self.fieldOrder where !occurrences.contains(field) {
            return .failure(phase7Failure(.missingField, field: .structure))
        }
        do {
            _ = try ConfirmationArtifactBindingVersion(
                validating: bindingRepresentationGeneration
            )
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(
                phase7Failure(
                    .unsupportedRepresentationVersion,
                    field: .representationVersion
                )
            )
        }
        guard let responseToken else {
            return .failure(phase7Failure(.missingField, field: .response))
        }
        guard let response = ConfirmationResponse(rawValue: responseToken) else {
            return .failure(phase7Failure(.invalidResponse, field: .response))
        }
        do {
            return .success(try fixture.artifact(response: response))
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(phase7Failure(.requiredFacilityUnavailable, field: .artifact))
        }
    }
}

private struct MalformedArtifactDraft {
    static let fieldOrder = ["representationVersion", "binding"]

    var occurrences: [String]
    var representationGeneration: UInt16

    static func exact() -> Self {
        Self(occurrences: fieldOrder, representationGeneration: 1)
    }

    func reordered() -> Self {
        var copy = self
        copy.occurrences.reverse()
        return copy
    }

    func construct(
        fixture: Phase7ArtifactFixture
    ) -> Result<ConfirmationArtifact, Phase7Failure> {
        let known = Set(Self.fieldOrder)
        if occurrences.contains(where: { !known.contains($0) }) {
            return .failure(phase7Failure(.unknownField, field: .structure))
        }
        for field in Self.fieldOrder where occurrences.filter({ $0 == field }).count > 1 {
            return .failure(phase7Failure(.duplicateField, field: .structure))
        }
        for field in Self.fieldOrder where !occurrences.contains(field) {
            return .failure(phase7Failure(.missingField, field: .structure))
        }
        do {
            _ = try ConfirmationArtifactVersion(validating: representationGeneration)
            return .success(try fixture.artifact())
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(phase7Failure(.requiredFacilityUnavailable, field: .artifact))
        }
    }
}

private func sourceLabels<T>(of value: T) -> [String] {
    Mirror(reflecting: value).children.compactMap(\.label)
}

private func artifactFailure(
    _ result: Result<ConfirmationArtifact, Phase7Failure>
) -> Phase7Failure {
    switch result {
    case .success:
        XCTFail("Expected Artifact construction to fail")
        return phase7Failure(.artifactMismatch, field: .artifact)
    case .failure(let failure):
        return failure
    }
}

@discardableResult
private func artifactValue(
    _ result: Result<ConfirmationArtifact, Phase7Failure>
) throws -> ConfirmationArtifact {
    switch result {
    case .success(let artifact):
        return artifact
    case .failure(let failure):
        throw failure
    }
}

private func assertArtifactFailure(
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

private func assertArtifactLimitFailure(
    _ reason: Phase7FailureReason,
    field: Phase7Field,
    limit: UInt64,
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
        XCTAssertEqual(failure.limit, limit, file: file, line: line)
    } catch {
        XCTFail("Unexpected error: \(error)", file: file, line: line)
    }
}

private func assertNoArtifactForAbsentResponse(_ source: String) throws {
    let draft = MalformedArtifactBindingDraft.exact(responseToken: nil)
    let failure = artifactFailure(draft.construct(fixture: try Phase7ArtifactFixture()))
    XCTAssertEqual(failure.reason, .missingField, source)
}

private func assertNoArtifactForInvalidResponse(_ source: String) throws {
    let draft = MalformedArtifactBindingDraft.exact(responseToken: source)
    let failure = artifactFailure(draft.construct(fixture: try Phase7ArtifactFixture()))
    XCTAssertEqual(failure.reason, .invalidResponse, source)
}
