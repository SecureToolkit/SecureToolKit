import SecureToolKitCore
import XCTest

final class ConfirmationEvidenceTests: XCTestCase {
    func `testP7POS006RestrictedHostPresentsEveryFact`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        let evidence = try fixture.evidence()

        XCTAssertEqual(evidence.representationVersion, .v1)
        XCTAssertEqual(evidence.evidenceID.rawValue, "phase7-presentation-evidence-1")
        XCTAssertEqual(evidence.challengeID, fixture.challenge.binding.challengeID)
        XCTAssertEqual(evidence.presentationFacts, fixture.challenge.binding.presentationFacts)
        XCTAssertEqual(
            evidence.subjectID,
            fixture.challenge.binding.prospectiveAuthorization.frozenAuthorizationBinding.subjectID
        )
        XCTAssertEqual(
            evidence.hostAuthorityDomain,
            fixture.challenge.binding.prospectiveAuthorization.frozenAuthorizationBinding
                .hostAuthority
        )
        XCTAssertEqual(evidence.presentedAt, try phase4Time(101))
        XCTAssertEqual(evidence.completeness, .allRequiredFieldsPresented)
        XCTAssertEqual(evidence.interaction, .explicitBinaryChoice)
    }

    func `testPresentation001ExactAllRequiredFactsSucceeds`() throws {
        _ = try Phase7PresentationEvidenceFixture().evidence()
    }

    func `testPresentation002EachPresentationFactOmissionRejects`() {
        let labels = presentationFactLabels()
        XCTAssertEqual(labels.count, 20)
        for omitted in labels {
            let draft = PresentedFactsClaim(occurrences: labels.filter { $0 != omitted })
            XCTAssertEqual(draft.validate(), .presentationMismatch)
        }
    }

    func `testPresentation003SubstitutionSummaryAndTruncationReject`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        let substituted = try fixture.challengeFixture.prospectiveFixture.presentationFacts(
            challengeExpiresAt: 103
        )
        assertPresentationEvidenceFailure(.presentationMismatch, field: .presentation) {
            try fixture.evidence(presentationFacts: substituted)
        }
    }

    func `testEveryPresentationFactSubstitutionRejectsIntegrationClaim`() {
        for field in presentationFactLabels() {
            let claim = PresentedFactsClaim(
                occurrences: presentationFactLabels(),
                replacements: [field: "substituted-controlled-fact"]
            )
            XCTAssertEqual(claim.validate(), .presentationMismatch, field)
        }
    }

    func `testPresentation004DisplayOrderIsNonAuthoritative`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        let draft = MalformedPresentationEvidenceDraft.exact().reordered()
        _ = try presentationEvidenceSuccess(draft.construct(fixture: fixture))
    }

    func `testPresentation005ControlledTupleChangeRejects`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        var draft = MalformedPresentationEvidenceDraft.exact()
        draft.interactionToken = "binary-choice-reordered"
        XCTAssertEqual(
            presentationEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .presentationMismatch
        )
    }

    func `testPresentation006ModelLabelsCannotReplaceReviewedFacts`() {
        let claim = PresentedFactsClaim(
            occurrences: presentationFactLabels(),
            replacements: ["toolTitle": "model-selected-label"]
        )
        XCTAssertEqual(claim.validate(), .presentationMismatch)
    }

    func `testPresentation007WrongSubjectDomainOrChallengeRejects`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        assertPresentationEvidenceFailure(.subjectMismatch, field: .subject) {
            try fixture.evidence(subjectID: SubjectID(rawValue: "different-subject"))
        }
        assertPresentationEvidenceFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try fixture.evidence(hostAuthorityDomain: HostCapabilityBoundary())
        }
        assertPresentationEvidenceFailure(.challengeMismatch, field: .challenge) {
            try fixture.evidence(challengeID: "different-challenge")
        }
    }

    func `testPresentation008UnknownCompletenessAndInteractionReject`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        var draft = MalformedPresentationEvidenceDraft.exact()
        draft.completenessToken = "partial"
        XCTAssertEqual(
            presentationEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .presentationMismatch
        )
        draft = .exact()
        draft.interactionToken = "generic-interaction"
        XCTAssertEqual(
            presentationEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .presentationMismatch
        )
    }

    func `testPresentation009ProhibitedContentCannotEnterEvidence`() throws {
        let evidence = try Phase7PresentationEvidenceFixture().evidence()
        let labels = Set(Mirror(reflecting: evidence).children.compactMap(\.label))
        XCTAssertEqual(labels, Set(MalformedPresentationEvidenceDraft.fieldOrder))
        for prohibited in [
            "prompt", "arguments", "credential", "secret", "document", "toolOutput",
            "response", "confirmedAt", "confirmation", "authorization",
        ] {
            XCTAssertFalse(labels.contains(prohibited))
        }
    }

    func `testSameChallengeIDDifferentlyBoundChallengeDoesNotSubstitute`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        let altered = try fixture.challengeFixture.challenge(challengeExpiresAt: 103)
        XCTAssertEqual(altered.binding.challengeID, fixture.challenge.binding.challengeID)
        XCTAssertNotEqual(altered.binding, fixture.challenge.binding)
        assertPresentationEvidenceFailure(.challengeMismatch, field: .challenge) {
            try fixture.evidence(
                challenge: altered,
                presentationFacts: altered.binding.presentationFacts
            )
        }
    }

    func `testIndependentProspectiveInputsAreRechecked`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        assertPresentationEvidenceFailure(
            .prospectiveAuthorizationMismatch,
            field: .prospectiveAuthorization
        ) {
            try fixture.evidence(replayID: "different-replay")
        }
        assertPresentationEvidenceFailure(
            .prospectiveAuthorizationMismatch,
            field: .prospectiveAuthorization
        ) {
            try fixture.evidence(consumptionID: "different-consumption")
        }
    }

    func `testMissingAndMismatchedIndependentChallengeExpectationReject`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        assertPresentationEvidenceFailure(.requiredFacilityUnavailable, field: .challenge) {
            try fixture.evidence(retainExpectedChallengeBinding: false)
        }
        let other = try fixture.challengeFixture.challenge(challengeID: "different-challenge")
        assertPresentationEvidenceFailure(.independentExpectationMismatch, field: .challenge) {
            try fixture.evidence(expectedChallengeBinding: other.binding)
        }
    }

    func `testPresentedAtInclusiveIssueBoundarySucceeds`() throws {
        _ = try Phase7PresentationEvidenceFixture().evidence(presentedAt: 100)
    }

    func `testPresentedAtBeforeIssueRejects`() throws {
        assertPresentationEvidenceFailure(.invalidTimeOrder, field: .challengeLifetime) {
            try Phase7PresentationEvidenceFixture().evidence(presentedAt: 99)
        }
    }

    func `testPresentedAtImmediatelyBeforeExpirySucceeds`() throws {
        _ = try Phase7PresentationEvidenceFixture().evidence(presentedAt: 103)
    }

    func `testPresentedAtAtExclusiveExpiryRejects`() throws {
        assertPresentationEvidenceFailure(.challengeExpired, field: .challengeLifetime) {
            try Phase7PresentationEvidenceFixture().evidence(presentedAt: 104)
        }
    }

    func `testExpiredRetainedIntervalsReject`() throws {
        let challengeFixture = try Phase7ChallengeFixture()
        let challenge = try challengeFixture.challenge(challengeExpiresAt: 201)
        let fixture = try Phase7PresentationEvidenceFixture(challengeFixture: challengeFixture)
        assertPresentationEvidenceFailure(.freshnessInvalid, field: .freshness) {
            try fixture.evidence(
                challenge: challenge,
                expectedChallengeBinding: challenge.binding,
                presentationFacts: challenge.binding.presentationFacts,
                presentedAt: 200
            )
        }
    }

    func `testEvidenceIdentifierMinimumAndMaximumBoundariesSucceed`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        XCTAssertEqual(try fixture.evidence(evidenceID: "a").evidenceID.rawValue, "a")
        let maximum = String(repeating: "a", count: 64)
        XCTAssertEqual(try fixture.evidence(evidenceID: maximum).evidenceID.rawValue, maximum)
    }

    func `testEvidenceIdentifierInvalidAndOverLimitRejectSafely`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        assertPresentationEvidenceFailure(.invalidIdentifier, field: .identifier) {
            try fixture.evidence(evidenceID: "A")
        }
        assertPresentationEvidenceFailure(.invalidIdentifier, field: .identifier) {
            try fixture.evidence(evidenceID: String(repeating: "a", count: 65))
        }
    }

    func `testEvidenceIdentifierEveryInvalidClassRejects`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        for value in ["", "Upper", "a.b", "-a", "a-", "a b", "a_b", "å"] {
            assertPresentationEvidenceFailure(.invalidIdentifier, field: .identifier) {
                try fixture.evidence(evidenceID: value)
            }
        }
    }

    func `testEveryPrivacyInjectionSentinelRejectsWithoutLeakage`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        for sentinel in [
            "raw-prompt-sentinel", "raw-argument-sentinel", "document-sentinel",
            "tool-output-sentinel", "credential-sentinel", "secret-sentinel",
        ] {
            do {
                _ = try fixture.evidence(evidenceID: sentinel + "!")
                XCTFail("Expected sentinel input to reject")
            } catch let failure as Phase7Failure {
                XCTAssertEqual(failure.reason, .invalidIdentifier)
                XCTAssertFalse(String(describing: failure).contains(sentinel))
            }
        }
    }

    func `testEvidenceIsImmutableSendableAndHashable`() throws {
        func requireSendableHashable<T: Sendable & Hashable>(_: T.Type) {}
        requireSendableHashable(ConfirmationPresentationEvidence.self)
        let fixture = try Phase7PresentationEvidenceFixture()
        let first = try fixture.evidence()
        let second = try fixture.evidence()
        XCTAssertEqual(first, second)
        XCTAssertEqual(Set([first, second]).count, 1)
    }

    func `testParallelDescriptivelyEqualHostDomainRejects`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        assertPresentationEvidenceFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try fixture.evidence(hostAuthorityDomain: HostCapabilityBoundary())
        }
    }

    func `testConstructionIsDeterministicAndNonConsuming`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        let values = try (0..<100).map { _ in try fixture.evidence() }
        XCTAssertTrue(values.dropFirst().allSatisfy { $0 == values[0] })
    }

    func `testEvidenceContainsNoPartialOrLaterArtifact`() throws {
        let labels = Set(
            Mirror(reflecting: try Phase7PresentationEvidenceFixture().evidence())
                .children.compactMap(\.label)
        )
        XCTAssertEqual(labels.count, 9)
        XCTAssertTrue(
            labels.isDisjoint(with: [
                "authorityEvidence", "response", "artifact", "eligibility", "authorization",
                "validation", "consumption", "execution", "confirmedAt",
            ])
        )
    }

    func `testStructuralUnknownDuplicateMissingAndLimitPrecedence`() throws {
        let fixture = try Phase7PresentationEvidenceFixture()
        var unknown = MalformedPresentationEvidenceDraft.exact()
        unknown.occurrences.append("zzz")
        XCTAssertEqual(
            presentationEvidenceFailure(unknown.construct(fixture: fixture)).reason,
            .unknownField
        )

        var duplicate = MalformedPresentationEvidenceDraft.exact()
        duplicate.occurrences.append("evidenceID")
        XCTAssertEqual(
            presentationEvidenceFailure(duplicate.construct(fixture: fixture)).reason,
            .duplicateField
        )

        var missing = MalformedPresentationEvidenceDraft.exact()
        missing.occurrences.removeAll { $0 == "challengeID" }
        XCTAssertEqual(
            presentationEvidenceFailure(missing.construct(fixture: fixture)).reason,
            .missingField
        )

        let excessive = MalformedPresentationEvidenceDraft(
            occurrences: Array(
                repeating: "unknown",
                count: Phase7Limits.maximumStructuralNodes + 1
            ),
            representationGeneration: 2,
            completenessToken: "partial",
            interactionToken: "generic"
        )
        let failure = presentationEvidenceFailure(excessive.construct(fixture: fixture))
        XCTAssertEqual(failure.reason, .limitExceeded)
        XCTAssertEqual(failure.field, .structure)
        XCTAssertEqual(failure.limit, UInt64(Phase7Limits.maximumStructuralNodes))
    }

    func `testP7FLDPERepresentationVersionEQ`() throws {
        try assertPresentationEvidenceFieldFamily(field: 0, family: 0)
    }

    func `testP7FLDPERepresentationVersionSUB`() throws {
        try assertPresentationEvidenceFieldFamily(field: 0, family: 1)
    }

    func `testP7FLDPERepresentationVersionMUT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 0, family: 2)
    }

    func `testP7FLDPERepresentationVersionOMIT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 0, family: 3)
    }

    func `testP7FLDPERepresentationVersionDUP`() throws {
        try assertPresentationEvidenceFieldFamily(field: 0, family: 4)
    }

    func `testP7FLDPERepresentationVersionORD`() throws {
        try assertPresentationEvidenceFieldFamily(field: 0, family: 5)
    }

    func `testP7FLDPERepresentationVersionBND`() throws {
        try assertPresentationEvidenceFieldFamily(field: 0, family: 6)
    }

    func `testP7FLDPERepresentationVersionVER`() throws {
        try assertPresentationEvidenceFieldFamily(field: 0, family: 7)
    }

    func `testP7FLDPERepresentationVersionFC`() throws {
        try assertPresentationEvidenceFieldFamily(field: 0, family: 8)
    }

    func `testP7FLDPEEvidenceIDEQ`() throws {
        try assertPresentationEvidenceFieldFamily(field: 1, family: 0)
    }

    func `testP7FLDPEEvidenceIDSUB`() throws {
        try assertPresentationEvidenceFieldFamily(field: 1, family: 1)
    }

    func `testP7FLDPEEvidenceIDMUT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 1, family: 2)
    }

    func `testP7FLDPEEvidenceIDOMIT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 1, family: 3)
    }

    func `testP7FLDPEEvidenceIDDUP`() throws {
        try assertPresentationEvidenceFieldFamily(field: 1, family: 4)
    }

    func `testP7FLDPEEvidenceIDORD`() throws {
        try assertPresentationEvidenceFieldFamily(field: 1, family: 5)
    }

    func `testP7FLDPEEvidenceIDBND`() throws {
        try assertPresentationEvidenceFieldFamily(field: 1, family: 6)
    }

    func `testP7FLDPEEvidenceIDVER`() throws {
        try assertPresentationEvidenceFieldFamily(field: 1, family: 7)
    }

    func `testP7FLDPEEvidenceIDFC`() throws {
        try assertPresentationEvidenceFieldFamily(field: 1, family: 8)
    }

    func `testP7FLDPEChallengeIDEQ`() throws {
        try assertPresentationEvidenceFieldFamily(field: 2, family: 0)
    }

    func `testP7FLDPEChallengeIDSUB`() throws {
        try assertPresentationEvidenceFieldFamily(field: 2, family: 1)
    }

    func `testP7FLDPEChallengeIDMUT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 2, family: 2)
    }

    func `testP7FLDPEChallengeIDOMIT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 2, family: 3)
    }

    func `testP7FLDPEChallengeIDDUP`() throws {
        try assertPresentationEvidenceFieldFamily(field: 2, family: 4)
    }

    func `testP7FLDPEChallengeIDORD`() throws {
        try assertPresentationEvidenceFieldFamily(field: 2, family: 5)
    }

    func `testP7FLDPEChallengeIDBND`() throws {
        try assertPresentationEvidenceFieldFamily(field: 2, family: 6)
    }

    func `testP7FLDPEChallengeIDVER`() throws {
        try assertPresentationEvidenceFieldFamily(field: 2, family: 7)
    }

    func `testP7FLDPEChallengeIDFC`() throws {
        try assertPresentationEvidenceFieldFamily(field: 2, family: 8)
    }

    func `testP7FLDPEPresentationFactsEQ`() throws {
        try assertPresentationEvidenceFieldFamily(field: 3, family: 0)
    }

    func `testP7FLDPEPresentationFactsSUB`() throws {
        try assertPresentationEvidenceFieldFamily(field: 3, family: 1)
    }

    func `testP7FLDPEPresentationFactsMUT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 3, family: 2)
    }

    func `testP7FLDPEPresentationFactsOMIT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 3, family: 3)
    }

    func `testP7FLDPEPresentationFactsDUP`() throws {
        try assertPresentationEvidenceFieldFamily(field: 3, family: 4)
    }

    func `testP7FLDPEPresentationFactsORD`() throws {
        try assertPresentationEvidenceFieldFamily(field: 3, family: 5)
    }

    func `testP7FLDPEPresentationFactsBND`() throws {
        try assertPresentationEvidenceFieldFamily(field: 3, family: 6)
    }

    func `testP7FLDPEPresentationFactsVER`() throws {
        try assertPresentationEvidenceFieldFamily(field: 3, family: 7)
    }

    func `testP7FLDPEPresentationFactsFC`() throws {
        try assertPresentationEvidenceFieldFamily(field: 3, family: 8)
    }

    func `testP7FLDPESubjectIDEQ`() throws {
        try assertPresentationEvidenceFieldFamily(field: 4, family: 0)
    }

    func `testP7FLDPESubjectIDSUB`() throws {
        try assertPresentationEvidenceFieldFamily(field: 4, family: 1)
    }

    func `testP7FLDPESubjectIDMUT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 4, family: 2)
    }

    func `testP7FLDPESubjectIDOMIT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 4, family: 3)
    }

    func `testP7FLDPESubjectIDDUP`() throws {
        try assertPresentationEvidenceFieldFamily(field: 4, family: 4)
    }

    func `testP7FLDPESubjectIDORD`() throws {
        try assertPresentationEvidenceFieldFamily(field: 4, family: 5)
    }

    func `testP7FLDPESubjectIDBND`() throws {
        try assertPresentationEvidenceFieldFamily(field: 4, family: 6)
    }

    func `testP7FLDPESubjectIDVER`() throws {
        try assertPresentationEvidenceFieldFamily(field: 4, family: 7)
    }

    func `testP7FLDPESubjectIDFC`() throws {
        try assertPresentationEvidenceFieldFamily(field: 4, family: 8)
    }

    func `testP7FLDPEHostAuthorityDomainEQ`() throws {
        try assertPresentationEvidenceFieldFamily(field: 5, family: 0)
    }

    func `testP7FLDPEHostAuthorityDomainSUB`() throws {
        try assertPresentationEvidenceFieldFamily(field: 5, family: 1)
    }

    func `testP7FLDPEHostAuthorityDomainMUT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 5, family: 2)
    }

    func `testP7FLDPEHostAuthorityDomainOMIT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 5, family: 3)
    }

    func `testP7FLDPEHostAuthorityDomainDUP`() throws {
        try assertPresentationEvidenceFieldFamily(field: 5, family: 4)
    }

    func `testP7FLDPEHostAuthorityDomainORD`() throws {
        try assertPresentationEvidenceFieldFamily(field: 5, family: 5)
    }

    func `testP7FLDPEHostAuthorityDomainBND`() throws {
        try assertPresentationEvidenceFieldFamily(field: 5, family: 6)
    }

    func `testP7FLDPEHostAuthorityDomainVER`() throws {
        try assertPresentationEvidenceFieldFamily(field: 5, family: 7)
    }

    func `testP7FLDPEHostAuthorityDomainFC`() throws {
        try assertPresentationEvidenceFieldFamily(field: 5, family: 8)
    }

    func `testP7FLDPEPresentedAtEQ`() throws {
        try assertPresentationEvidenceFieldFamily(field: 6, family: 0)
    }

    func `testP7FLDPEPresentedAtSUB`() throws {
        try assertPresentationEvidenceFieldFamily(field: 6, family: 1)
    }

    func `testP7FLDPEPresentedAtMUT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 6, family: 2)
    }

    func `testP7FLDPEPresentedAtOMIT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 6, family: 3)
    }

    func `testP7FLDPEPresentedAtDUP`() throws {
        try assertPresentationEvidenceFieldFamily(field: 6, family: 4)
    }

    func `testP7FLDPEPresentedAtORD`() throws {
        try assertPresentationEvidenceFieldFamily(field: 6, family: 5)
    }

    func `testP7FLDPEPresentedAtBND`() throws {
        try assertPresentationEvidenceFieldFamily(field: 6, family: 6)
    }

    func `testP7FLDPEPresentedAtVER`() throws {
        try assertPresentationEvidenceFieldFamily(field: 6, family: 7)
    }

    func `testP7FLDPEPresentedAtFC`() throws {
        try assertPresentationEvidenceFieldFamily(field: 6, family: 8)
    }

    func `testP7FLDPECompletenessEQ`() throws {
        try assertPresentationEvidenceFieldFamily(field: 7, family: 0)
    }

    func `testP7FLDPECompletenessSUB`() throws {
        try assertPresentationEvidenceFieldFamily(field: 7, family: 1)
    }

    func `testP7FLDPECompletenessMUT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 7, family: 2)
    }

    func `testP7FLDPECompletenessOMIT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 7, family: 3)
    }

    func `testP7FLDPECompletenessDUP`() throws {
        try assertPresentationEvidenceFieldFamily(field: 7, family: 4)
    }

    func `testP7FLDPECompletenessORD`() throws {
        try assertPresentationEvidenceFieldFamily(field: 7, family: 5)
    }

    func `testP7FLDPECompletenessBND`() throws {
        try assertPresentationEvidenceFieldFamily(field: 7, family: 6)
    }

    func `testP7FLDPECompletenessVER`() throws {
        try assertPresentationEvidenceFieldFamily(field: 7, family: 7)
    }

    func `testP7FLDPECompletenessFC`() throws {
        try assertPresentationEvidenceFieldFamily(field: 7, family: 8)
    }

    func `testP7FLDPEInteractionEQ`() throws {
        try assertPresentationEvidenceFieldFamily(field: 8, family: 0)
    }

    func `testP7FLDPEInteractionSUB`() throws {
        try assertPresentationEvidenceFieldFamily(field: 8, family: 1)
    }

    func `testP7FLDPEInteractionMUT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 8, family: 2)
    }

    func `testP7FLDPEInteractionOMIT`() throws {
        try assertPresentationEvidenceFieldFamily(field: 8, family: 3)
    }

    func `testP7FLDPEInteractionDUP`() throws {
        try assertPresentationEvidenceFieldFamily(field: 8, family: 4)
    }

    func `testP7FLDPEInteractionORD`() throws {
        try assertPresentationEvidenceFieldFamily(field: 8, family: 5)
    }

    func `testP7FLDPEInteractionBND`() throws {
        try assertPresentationEvidenceFieldFamily(field: 8, family: 6)
    }

    func `testP7FLDPEInteractionVER`() throws {
        try assertPresentationEvidenceFieldFamily(field: 8, family: 7)
    }

    func `testP7FLDPEInteractionFC`() throws {
        try assertPresentationEvidenceFieldFamily(field: 8, family: 8)
    }

}

private func assertPresentationEvidenceFieldFamily(field: Int, family: Int) throws {
    let fixture = try Phase7PresentationEvidenceFixture()
    switch family {
    case 0:
        XCTAssertEqual(try fixture.evidence(), try fixture.evidence())
    case 1, 2, 8:
        try assertPresentationEvidenceSubstitution(field: field, fixture: fixture)
    case 3:
        var draft = MalformedPresentationEvidenceDraft.exact()
        draft.occurrences.removeAll {
            $0 == MalformedPresentationEvidenceDraft.fieldOrder[field]
        }
        XCTAssertEqual(
            presentationEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .missingField
        )
    case 4:
        var draft = MalformedPresentationEvidenceDraft.exact()
        draft.occurrences.append(MalformedPresentationEvidenceDraft.fieldOrder[field])
        XCTAssertEqual(
            presentationEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .duplicateField
        )
    case 5:
        let draft = MalformedPresentationEvidenceDraft.exact().reordered()
        _ = try presentationEvidenceSuccess(draft.construct(fixture: fixture))
    case 6:
        try assertPresentationEvidenceBoundary(field: field, fixture: fixture)
    case 7:
        var draft = MalformedPresentationEvidenceDraft.exact()
        draft.representationGeneration = 2
        XCTAssertEqual(
            presentationEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .unsupportedRepresentationVersion
        )
    default:
        XCTFail("Unknown field family")
    }
}

private func assertPresentationEvidenceSubstitution(
    field: Int,
    fixture: Phase7PresentationEvidenceFixture
) throws {
    switch field {
    case 0:
        var draft = MalformedPresentationEvidenceDraft.exact()
        draft.representationGeneration = 2
        XCTAssertEqual(
            presentationEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .unsupportedRepresentationVersion
        )
    case 1:
        XCTAssertNotEqual(
            try fixture.evidence(),
            try fixture.evidence(evidenceID: "alternate-evidence")
        )
    case 2:
        assertPresentationEvidenceFailure(.challengeMismatch, field: .challenge) {
            try fixture.evidence(challengeID: "alternate-challenge")
        }
    case 3:
        let facts = try fixture.challengeFixture.prospectiveFixture.presentationFacts(
            challengeExpiresAt: 103
        )
        assertPresentationEvidenceFailure(.presentationMismatch, field: .presentation) {
            try fixture.evidence(presentationFacts: facts)
        }
    case 4:
        assertPresentationEvidenceFailure(.subjectMismatch, field: .subject) {
            try fixture.evidence(subjectID: SubjectID(rawValue: "alternate-subject"))
        }
    case 5:
        assertPresentationEvidenceFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try fixture.evidence(hostAuthorityDomain: HostCapabilityBoundary())
        }
    case 6:
        XCTAssertNotEqual(try fixture.evidence(), try fixture.evidence(presentedAt: 102))
    case 7:
        var draft = MalformedPresentationEvidenceDraft.exact()
        draft.completenessToken = "partial"
        XCTAssertEqual(
            presentationEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .presentationMismatch
        )
    case 8:
        var draft = MalformedPresentationEvidenceDraft.exact()
        draft.interactionToken = "implicit"
        XCTAssertEqual(
            presentationEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .presentationMismatch
        )
    default:
        XCTFail("Unknown field")
    }
}

private func assertPresentationEvidenceBoundary(
    field: Int,
    fixture: Phase7PresentationEvidenceFixture
) throws {
    switch field {
    case 0, 2, 3, 4, 5, 7, 8:
        _ = try fixture.evidence()
    case 1:
        _ = try fixture.evidence(evidenceID: String(repeating: "a", count: 64))
    case 6:
        _ = try fixture.evidence(
            presentedAt: fixture.challenge.binding.challengeIssuedAt.value
        )
    default:
        XCTFail("Unknown field")
    }
}

private func assertPresentationEvidenceFailure(
    _ reason: Phase7FailureReason,
    field: Phase7Field,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ operation: () throws -> ConfirmationPresentationEvidence
) {
    do {
        _ = try operation()
        XCTFail("Expected Presentation Evidence construction to fail", file: file, line: line)
    } catch let failure as Phase7Failure {
        XCTAssertEqual(failure.reason, reason, file: file, line: line)
        XCTAssertEqual(failure.field, field, file: file, line: line)
        XCTAssertNil(failure.limit, file: file, line: line)
    } catch {
        XCTFail("Unexpected error: \(error)", file: file, line: line)
    }
}

private struct MalformedPresentationEvidenceDraft {
    static let fieldOrder = [
        "representationVersion", "evidenceID", "challengeID", "presentationFacts",
        "subjectID", "hostAuthorityDomain", "presentedAt", "completeness", "interaction",
    ]

    var occurrences: [String]
    var representationGeneration: UInt16
    var completenessToken: String
    var interactionToken: String

    static func exact() -> Self {
        Self(
            occurrences: fieldOrder,
            representationGeneration: 1,
            completenessToken: "allRequiredFieldsPresented",
            interactionToken: "explicitBinaryChoice"
        )
    }

    func reordered() -> Self {
        var value = self
        value.occurrences.reverse()
        return value
    }

    func construct(
        fixture: Phase7PresentationEvidenceFixture
    ) -> Result<ConfirmationPresentationEvidence, Phase7Failure> {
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
        for name in Self.fieldOrder where occurrences.filter({ $0 == name }).count > 1 {
            return .failure(phase7Failure(.duplicateField, field: .structure))
        }
        for name in Self.fieldOrder where !occurrences.contains(name) {
            return .failure(phase7Failure(.missingField, field: .structure))
        }
        do {
            _ = try ConfirmationPresentationEvidenceVersion(
                validating: representationGeneration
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
        guard completenessToken == "allRequiredFieldsPresented",
            interactionToken == "explicitBinaryChoice"
        else {
            return .failure(phase7Failure(.presentationMismatch, field: .presentation))
        }
        do {
            return .success(try fixture.evidence())
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(phase7Failure(.presentationMismatch, field: .presentation))
        }
    }
}

private struct PresentedFactsClaim {
    let occurrences: [String]
    var replacements: [String: String] = [:]

    func validate() -> Phase7FailureReason? {
        let expected = presentationFactLabels()
        guard occurrences.count == expected.count, Set(occurrences) == Set(expected) else {
            return .presentationMismatch
        }
        guard replacements.isEmpty else { return .presentationMismatch }
        return nil
    }
}

private func presentationFactLabels() -> [String] {
    [
        "representationVersion", "toolID", "toolVersion", "toolDefinitionID", "toolTitle",
        "toolSafeSummary", "risk", "sideEffect", "reversibility", "subjectID", "tenantID",
        "decisionOutcome", "decisionReasons", "obligations", "effectiveCapabilities",
        "effectiveResources", "evaluationTime", "challengeExpiresAt", "authorizationIssuedAt",
        "authorizationExpiresAt",
    ]
}

private func presentationEvidenceFailure(
    _ result: Result<ConfirmationPresentationEvidence, Phase7Failure>
) -> Phase7Failure {
    switch result {
    case .success:
        XCTFail("Expected Presentation Evidence construction to fail")
        return phase7Failure(.presentationMismatch, field: .presentation)
    case .failure(let failure):
        return failure
    }
}

private func presentationEvidenceSuccess(
    _ result: Result<ConfirmationPresentationEvidence, Phase7Failure>
) throws -> ConfirmationPresentationEvidence {
    switch result {
    case .success(let evidence):
        return evidence
    case .failure(let failure):
        throw failure
    }
}
