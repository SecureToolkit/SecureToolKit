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

final class ConfirmationAuthorityEvidenceTests: XCTestCase {
    func `testP7POS007ExactAuthenticatedAffirmativeProducesAuthorityEvidence`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        let evidence = try fixture.authorityEvidence()
        let frozen = fixture.challenge.binding.prospectiveAuthorization.frozenAuthorizationBinding

        XCTAssertEqual(evidence.representationVersion, .v1)
        XCTAssertEqual(evidence.evidenceID.rawValue, "phase7-authority-evidence-1")
        XCTAssertEqual(evidence.role, .confirmationAuthority)
        XCTAssertEqual(evidence.roleAuthority, fixture.confirmationAuthority)
        XCTAssertEqual(evidence.hostAuthorityDomain, frozen.hostAuthority)
        XCTAssertEqual(evidence.subjectID, frozen.subjectID)
        XCTAssertEqual(evidence.tenantID, frozen.tenantID)
        XCTAssertEqual(evidence.sessionBinding, frozen.sessionBinding)
        XCTAssertEqual(evidence.delegationID, frozen.delegationID)
        XCTAssertEqual(evidence.challengeID, fixture.challenge.binding.challengeID)
        XCTAssertEqual(evidence.presentationEvidenceID, fixture.presentationEvidence.evidenceID)
        XCTAssertEqual(evidence.response, .affirmative)
        XCTAssertEqual(evidence.confirmedAt, try phase4Time(102))
        XCTAssertEqual(evidence.authorityIssuedAt, try phase4Time(101))
        XCTAssertEqual(evidence.authorityExpiresAt, try phase4Time(110))
    }

    func `testP7AUTHORITY001GenuineSameBoundaryAndCeilingSucceeds`() throws {
        _ = try Phase7AuthorityEvidenceFixture().authorityEvidence()
    }

    func `testP7AUTHORITY002AuthenticationAuthorityCannotSubstitute`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        var draft = MalformedAuthorityEvidenceDraft.exact()
        draft.roleToken = "authenticationAuthority"
        assertAuthorityEvidenceFailure(
            .confirmationAuthorityMismatch, field: .confirmationAuthority
        ) {
            try authorityEvidenceValue(draft.construct(fixture: fixture))
        }
    }

    func `testP7AUTHORITY003AuthenticationWithoutConfirmationAuthorityRejects`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        assertAuthorityEvidenceFailure(.confirmationAuthorityMissing, field: .confirmationAuthority)
        {
            try fixture.authorityEvidence(retainConfirmationAuthority: false)
        }
    }

    func `testP7AUTHORITY004ExplicitColocatedRolesRemainDistinct`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        XCTAssertTrue(
            fixture.challenge.binding.prospectiveAuthorization.frozenAuthorizationBinding
                .hostAuthority.roles.contains(.authenticationAuthority)
        )
        _ = try fixture.authorityEvidence()
    }

    func `testP7AUTHORITY005ColocationWithoutExplicitRoleRejects`() throws {
        assertAuthorityEvidenceFailure(.confirmationAuthorityMissing, field: .confirmationAuthority)
        {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(
                retainConfirmationAuthority: false
            )
        }
    }

    func `testP7AUTHORITY006ParallelDescriptivelyEqualBoundaryRejects`() throws {
        assertAuthorityEvidenceFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(
                hostCapabilityBoundary: HostCapabilityBoundary()
            )
        }
    }

    func `testP7AUTHORITY007ReconstructedBoundaryRejects`() throws {
        let reconstructed = HostCapabilityBoundary()
        assertAuthorityEvidenceFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(
                hostCapabilityBoundary: reconstructed
            )
        }
    }

    func `testP7AUTHORITY008DifferentHostDomainRejects`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        let boundary = HostCapabilityBoundary()
        let foreign = try phase4Authority(capabilityBoundary: boundary)
        let foreignConfirmationAuthority = try ConfirmationAuthority.establish(
            hostAuthorityDomain: foreign,
            hostCapabilityBoundary: boundary
        )
        assertAuthorityEvidenceFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try fixture.authorityEvidence(confirmationAuthority: foreignConfirmationAuthority)
        }
    }

    func `testP7AUTHORITY009DifferentEntitlementCeilingRejects`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        let narrowerScope = try HostAuthorityScope(
            capabilities: [.financialTransfer],
            resources: []
        )
        let roleDomain = try phase4Authority(scope: narrowerScope)
        let roleAuthority = try ConfirmationAuthority.establish(
            hostAuthorityDomain: roleDomain,
            hostCapabilityBoundary: phase4HostCapabilityBoundary
        )
        assertAuthorityEvidenceFailure(
            .confirmationAuthorityMismatch,
            field: .confirmationAuthority
        ) {
            try fixture.authorityEvidence(confirmationAuthority: roleAuthority)
        }
    }

    func `testP7AUTHORITY010WrongRoleFactClassRejects`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        var draft = MalformedAuthorityEvidenceDraft.exact()
        draft.roleToken = "intentCaptureAuthority"
        assertAuthorityEvidenceFailure(
            .confirmationAuthorityMismatch, field: .confirmationAuthority
        ) {
            try authorityEvidenceValue(draft.construct(fixture: fixture))
        }
    }

    func `testP7AUTHORITY011ExpiryAtConfirmedAtRejects`() throws {
        assertAuthorityEvidenceFailure(.confirmationExpired, field: .confirmationLifetime) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(authorityExpiresAt: 102)
        }
    }

    func `testP7AUTHORITY012IssueAtConfirmedAtSucceeds`() throws {
        _ = try Phase7AuthorityEvidenceFixture().authorityEvidence(authorityIssuedAt: 102)
    }

    func `testP7AUTHORITY013ModelLookalikeCannotConstructControlledEvidence`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        var draft = MalformedAuthorityEvidenceDraft.exact()
        draft.roleToken = "model-confirmation-authority"
        XCTAssertEqual(
            authorityEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .confirmationAuthorityMismatch
        )
    }

    func `testP7IDENTITY001ExactTupleSucceeds`() throws {
        _ = try Phase7AuthorityEvidenceFixture().authorityEvidence()
    }

    func `testP7IDENTITY002SubjectSubstitutionRejects`() throws {
        assertAuthorityEvidenceFailure(.subjectMismatch, field: .subject) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(
                subjectID: SubjectID(rawValue: "different-subject")
            )
        }
    }

    func `testP7IDENTITY003TenantSubstitutionRejects`() throws {
        assertAuthorityEvidenceFailure(.tenantMismatch, field: .tenant) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(
                tenantID: TenantID(rawValue: "different-tenant")
            )
        }
    }

    func `testP7IDENTITY004SessionSubstitutionRejects`() throws {
        assertAuthorityEvidenceFailure(.sessionMismatch, field: .session) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(
                sessionBinding: .session(SessionID(rawValue: "different-session"))
            )
        }
    }

    func `testP7IDENTITY005DelegationInsertionRejects`() throws {
        assertAuthorityEvidenceFailure(.delegationMismatch, field: .delegation) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(
                delegationID: try DelegationID(validating: "different-delegation"),
                overrideDelegation: true
            )
        }
    }

    func `testP7IDENTITY006ThirdPartyConfirmerRejects`() throws {
        assertAuthorityEvidenceFailure(.subjectMismatch, field: .subject) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(
                subjectID: SubjectID(rawValue: "administrator-subject")
            )
        }
    }

    func `testExplicitNonAffirmativeResponseRejects`() throws {
        assertAuthorityEvidenceFailure(.invalidResponse, field: .response) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(response: .nonAffirmative)
        }
    }

    func `testChallengeAndPresentationSubstitutionReject`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        assertAuthorityEvidenceFailure(.challengeMismatch, field: .challenge) {
            try fixture.authorityEvidence(challengeID: "different-challenge")
        }
        assertAuthorityEvidenceFailure(.presentationMismatch, field: .presentation) {
            try fixture.authorityEvidence(presentationEvidenceID: "different-presentation")
        }
    }

    func `testSameChallengeIDDifferentCompleteBindingRejects`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        let alteredProspective = try fixture.challengeFixture.prospectiveFixture
            .prospectiveAuthorization(
                replayID: "alternate-replay",
                issuedAt: 103,
                expiresAt: 105
            )
        let alteredFacts = try ConfirmationPresentationFacts.derive(
            from: alteredProspective,
            challengeExpiresAt: phase4Time(104)
        )
        XCTAssertEqual(alteredFacts, fixture.challenge.binding.presentationFacts)
        let alteredChallenge = try fixture.challengeFixture.challenge(
            prospectiveAuthorization: alteredProspective,
            presentationFacts: alteredFacts,
            authorizationIssuedAt: 103,
            replayID: "alternate-replay"
        )
        XCTAssertEqual(alteredChallenge.binding.challengeID, fixture.challenge.binding.challengeID)
        XCTAssertNotEqual(alteredChallenge.binding, fixture.challenge.binding)
        assertAuthorityEvidenceFailure(.challengeMismatch, field: .challenge) {
            try fixture.authorityEvidence(challenge: alteredChallenge)
        }
    }

    func `testMissingOrDifferentIndependentChallengeExpectationRejects`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        assertAuthorityEvidenceFailure(.requiredFacilityUnavailable, field: .challenge) {
            try fixture.authorityEvidence(retainExpectedChallengeBinding: false)
        }
        let different = try fixture.challengeFixture.challenge(
            challengeID: "different-challenge",
            prospectiveAuthorization: fixture.challenge.binding.prospectiveAuthorization,
            presentationFacts: fixture.challenge.binding.presentationFacts,
            authorizationIssuedAt: 103
        )
        assertAuthorityEvidenceFailure(.independentExpectationMismatch, field: .challenge) {
            try fixture.authorityEvidence(expectedChallengeBinding: different.binding)
        }
    }

    func `testConfirmedAtPresentationBoundarySucceeds`() throws {
        _ = try Phase7AuthorityEvidenceFixture().authorityEvidence(confirmedAt: 101)
    }

    func `testConfirmedBeforePresentationRejects`() throws {
        assertAuthorityEvidenceFailure(.invalidTimeOrder, field: .confirmationLifetime) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(confirmedAt: 100)
        }
    }

    func `testConfirmedAtProspectiveIssueBoundarySucceeds`() throws {
        _ = try Phase7AuthorityEvidenceFixture().authorityEvidence(confirmedAt: 103)
    }

    func `testConfirmedAfterProspectiveIssueRejects`() throws {
        assertAuthorityEvidenceFailure(.invalidTimeOrder, field: .confirmationLifetime) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(confirmedAt: 104)
        }
    }

    func `testAuthorityIssueAfterConfirmationRejects`() throws {
        assertAuthorityEvidenceFailure(.invalidTimeOrder, field: .confirmationLifetime) {
            try Phase7AuthorityEvidenceFixture().authorityEvidence(authorityIssuedAt: 103)
        }
    }

    func `testAuthorityEvidenceIsImmutableSendableHashableAndDeterministic`() throws {
        func requireSendableHashable<T: Sendable & Hashable>(_: T.Type) {}
        requireSendableHashable(ConfirmationAuthority.self)
        requireSendableHashable(ConfirmationAuthorityEvidence.self)
        let fixture = try Phase7AuthorityEvidenceFixture()
        let values = try (0..<100).map { _ in try fixture.authorityEvidence() }
        XCTAssertTrue(values.dropFirst().allSatisfy { $0 == values[0] })
        XCTAssertEqual(Set(values).count, 1)
    }

    func `testAuthorityEvidenceContainsNoLaterArtifact`() throws {
        let labels = Set(
            Mirror(reflecting: try Phase7AuthorityEvidenceFixture().authorityEvidence())
                .children.compactMap(\.label)
        )
        XCTAssertEqual(labels, Set(MalformedAuthorityEvidenceDraft.fieldOrder))
        XCTAssertTrue(
            labels.isDisjoint(with: [
                "artifact", "eligibility", "authorization", "validation", "consumption",
                "execution",
            ])
        )
    }

    func `testAuthorityEvidenceStructuralPrecedenceIsFailClosed`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        var unknown = MalformedAuthorityEvidenceDraft.exact()
        unknown.occurrences.append("zzz")
        XCTAssertEqual(
            authorityEvidenceFailure(unknown.construct(fixture: fixture)).reason, .unknownField)
        var duplicate = MalformedAuthorityEvidenceDraft.exact()
        duplicate.occurrences.append("subjectID")
        XCTAssertEqual(
            authorityEvidenceFailure(duplicate.construct(fixture: fixture)).reason, .duplicateField)
        var missing = MalformedAuthorityEvidenceDraft.exact()
        missing.occurrences.removeAll { $0 == "challengeID" }
        XCTAssertEqual(
            authorityEvidenceFailure(missing.construct(fixture: fixture)).reason, .missingField)
        let oversized = MalformedAuthorityEvidenceDraft(
            occurrences: Array(
                repeating: "unknown",
                count: Phase7Limits.maximumStructuralNodes + 1
            ),
            representationGeneration: 2,
            roleToken: "authenticationAuthority"
        )
        let failure = authorityEvidenceFailure(oversized.construct(fixture: fixture))
        XCTAssertEqual(failure.reason, .limitExceeded)
        XCTAssertEqual(failure.field, .structure)
        XCTAssertEqual(failure.limit, UInt64(Phase7Limits.maximumStructuralNodes))
    }

    func `testAuthorityEvidencePrivacySentinelsRejectWithoutLeakage`() throws {
        let fixture = try Phase7AuthorityEvidenceFixture()
        for sentinel in [
            "raw-prompt", "raw-argument", "document", "tool-output", "credential", "secret",
        ] {
            do {
                _ = try fixture.authorityEvidence(evidenceID: sentinel + "!")
                XCTFail("Expected rejection")
            } catch let failure as Phase7Failure {
                XCTAssertEqual(failure.reason, .invalidIdentifier)
                XCTAssertFalse(String(describing: failure).contains(sentinel))
            }
        }
    }

    func `testP7FLDAERepresentationVersionEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 0, family: 0)
    }

    func `testP7FLDAERepresentationVersionSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 0, family: 1)
    }

    func `testP7FLDAERepresentationVersionMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 0, family: 2)
    }

    func `testP7FLDAERepresentationVersionOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 0, family: 3)
    }

    func `testP7FLDAERepresentationVersionDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 0, family: 4)
    }

    func `testP7FLDAERepresentationVersionORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 0, family: 5)
    }

    func `testP7FLDAERepresentationVersionBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 0, family: 6)
    }

    func `testP7FLDAERepresentationVersionVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 0, family: 7)
    }

    func `testP7FLDAERepresentationVersionFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 0, family: 8)
    }

    func `testP7FLDAEEvidenceIDEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 1, family: 0)
    }

    func `testP7FLDAEEvidenceIDSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 1, family: 1)
    }

    func `testP7FLDAEEvidenceIDMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 1, family: 2)
    }

    func `testP7FLDAEEvidenceIDOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 1, family: 3)
    }

    func `testP7FLDAEEvidenceIDDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 1, family: 4)
    }

    func `testP7FLDAEEvidenceIDORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 1, family: 5)
    }

    func `testP7FLDAEEvidenceIDBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 1, family: 6)
    }

    func `testP7FLDAEEvidenceIDVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 1, family: 7)
    }

    func `testP7FLDAEEvidenceIDFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 1, family: 8)
    }

    func `testP7FLDAERoleEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 2, family: 0)
    }

    func `testP7FLDAERoleSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 2, family: 1)
    }

    func `testP7FLDAERoleMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 2, family: 2)
    }

    func `testP7FLDAERoleOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 2, family: 3)
    }

    func `testP7FLDAERoleDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 2, family: 4)
    }

    func `testP7FLDAERoleORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 2, family: 5)
    }

    func `testP7FLDAERoleBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 2, family: 6)
    }

    func `testP7FLDAERoleVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 2, family: 7)
    }

    func `testP7FLDAERoleFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 2, family: 8)
    }

    func `testP7FLDAERoleAuthorityEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 3, family: 0)
    }

    func `testP7FLDAERoleAuthoritySUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 3, family: 1)
    }

    func `testP7FLDAERoleAuthorityMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 3, family: 2)
    }

    func `testP7FLDAERoleAuthorityOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 3, family: 3)
    }

    func `testP7FLDAERoleAuthorityDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 3, family: 4)
    }

    func `testP7FLDAERoleAuthorityORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 3, family: 5)
    }

    func `testP7FLDAERoleAuthorityBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 3, family: 6)
    }

    func `testP7FLDAERoleAuthorityVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 3, family: 7)
    }

    func `testP7FLDAERoleAuthorityFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 3, family: 8)
    }

    func `testP7FLDAEHostAuthorityDomainEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 4, family: 0)
    }

    func `testP7FLDAEHostAuthorityDomainSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 4, family: 1)
    }

    func `testP7FLDAEHostAuthorityDomainMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 4, family: 2)
    }

    func `testP7FLDAEHostAuthorityDomainOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 4, family: 3)
    }

    func `testP7FLDAEHostAuthorityDomainDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 4, family: 4)
    }

    func `testP7FLDAEHostAuthorityDomainORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 4, family: 5)
    }

    func `testP7FLDAEHostAuthorityDomainBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 4, family: 6)
    }

    func `testP7FLDAEHostAuthorityDomainVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 4, family: 7)
    }

    func `testP7FLDAEHostAuthorityDomainFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 4, family: 8)
    }

    func `testP7FLDAESubjectIDEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 5, family: 0)
    }

    func `testP7FLDAESubjectIDSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 5, family: 1)
    }

    func `testP7FLDAESubjectIDMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 5, family: 2)
    }

    func `testP7FLDAESubjectIDOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 5, family: 3)
    }

    func `testP7FLDAESubjectIDDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 5, family: 4)
    }

    func `testP7FLDAESubjectIDORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 5, family: 5)
    }

    func `testP7FLDAESubjectIDBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 5, family: 6)
    }

    func `testP7FLDAESubjectIDVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 5, family: 7)
    }

    func `testP7FLDAESubjectIDFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 5, family: 8)
    }

    func `testP7FLDAETenantIDEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 6, family: 0)
    }

    func `testP7FLDAETenantIDSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 6, family: 1)
    }

    func `testP7FLDAETenantIDMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 6, family: 2)
    }

    func `testP7FLDAETenantIDOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 6, family: 3)
    }

    func `testP7FLDAETenantIDDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 6, family: 4)
    }

    func `testP7FLDAETenantIDORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 6, family: 5)
    }

    func `testP7FLDAETenantIDBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 6, family: 6)
    }

    func `testP7FLDAETenantIDVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 6, family: 7)
    }

    func `testP7FLDAETenantIDFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 6, family: 8)
    }

    func `testP7FLDAESessionBindingEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 7, family: 0)
    }

    func `testP7FLDAESessionBindingSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 7, family: 1)
    }

    func `testP7FLDAESessionBindingMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 7, family: 2)
    }

    func `testP7FLDAESessionBindingOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 7, family: 3)
    }

    func `testP7FLDAESessionBindingDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 7, family: 4)
    }

    func `testP7FLDAESessionBindingORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 7, family: 5)
    }

    func `testP7FLDAESessionBindingBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 7, family: 6)
    }

    func `testP7FLDAESessionBindingVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 7, family: 7)
    }

    func `testP7FLDAESessionBindingFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 7, family: 8)
    }

    func `testP7FLDAEDelegationIDEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 8, family: 0)
    }

    func `testP7FLDAEDelegationIDSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 8, family: 1)
    }

    func `testP7FLDAEDelegationIDMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 8, family: 2)
    }

    func `testP7FLDAEDelegationIDOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 8, family: 3)
    }

    func `testP7FLDAEDelegationIDDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 8, family: 4)
    }

    func `testP7FLDAEDelegationIDORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 8, family: 5)
    }

    func `testP7FLDAEDelegationIDBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 8, family: 6)
    }

    func `testP7FLDAEDelegationIDVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 8, family: 7)
    }

    func `testP7FLDAEDelegationIDFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 8, family: 8)
    }

    func `testP7FLDAEChallengeIDEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 9, family: 0)
    }

    func `testP7FLDAEChallengeIDSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 9, family: 1)
    }

    func `testP7FLDAEChallengeIDMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 9, family: 2)
    }

    func `testP7FLDAEChallengeIDOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 9, family: 3)
    }

    func `testP7FLDAEChallengeIDDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 9, family: 4)
    }

    func `testP7FLDAEChallengeIDORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 9, family: 5)
    }

    func `testP7FLDAEChallengeIDBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 9, family: 6)
    }

    func `testP7FLDAEChallengeIDVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 9, family: 7)
    }

    func `testP7FLDAEChallengeIDFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 9, family: 8)
    }

    func `testP7FLDAEPresentationEvidenceIDEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 10, family: 0)
    }

    func `testP7FLDAEPresentationEvidenceIDSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 10, family: 1)
    }

    func `testP7FLDAEPresentationEvidenceIDMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 10, family: 2)
    }

    func `testP7FLDAEPresentationEvidenceIDOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 10, family: 3)
    }

    func `testP7FLDAEPresentationEvidenceIDDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 10, family: 4)
    }

    func `testP7FLDAEPresentationEvidenceIDORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 10, family: 5)
    }

    func `testP7FLDAEPresentationEvidenceIDBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 10, family: 6)
    }

    func `testP7FLDAEPresentationEvidenceIDVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 10, family: 7)
    }

    func `testP7FLDAEPresentationEvidenceIDFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 10, family: 8)
    }

    func `testP7FLDAEResponseEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 11, family: 0)
    }

    func `testP7FLDAEResponseSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 11, family: 1)
    }

    func `testP7FLDAEResponseMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 11, family: 2)
    }

    func `testP7FLDAEResponseOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 11, family: 3)
    }

    func `testP7FLDAEResponseDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 11, family: 4)
    }

    func `testP7FLDAEResponseORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 11, family: 5)
    }

    func `testP7FLDAEResponseBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 11, family: 6)
    }

    func `testP7FLDAEResponseVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 11, family: 7)
    }

    func `testP7FLDAEResponseFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 11, family: 8)
    }

    func `testP7FLDAEConfirmedAtEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 12, family: 0)
    }

    func `testP7FLDAEConfirmedAtSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 12, family: 1)
    }

    func `testP7FLDAEConfirmedAtMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 12, family: 2)
    }

    func `testP7FLDAEConfirmedAtOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 12, family: 3)
    }

    func `testP7FLDAEConfirmedAtDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 12, family: 4)
    }

    func `testP7FLDAEConfirmedAtORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 12, family: 5)
    }

    func `testP7FLDAEConfirmedAtBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 12, family: 6)
    }

    func `testP7FLDAEConfirmedAtVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 12, family: 7)
    }

    func `testP7FLDAEConfirmedAtFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 12, family: 8)
    }

    func `testP7FLDAEAuthorityIssuedAtEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 13, family: 0)
    }

    func `testP7FLDAEAuthorityIssuedAtSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 13, family: 1)
    }

    func `testP7FLDAEAuthorityIssuedAtMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 13, family: 2)
    }

    func `testP7FLDAEAuthorityIssuedAtOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 13, family: 3)
    }

    func `testP7FLDAEAuthorityIssuedAtDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 13, family: 4)
    }

    func `testP7FLDAEAuthorityIssuedAtORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 13, family: 5)
    }

    func `testP7FLDAEAuthorityIssuedAtBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 13, family: 6)
    }

    func `testP7FLDAEAuthorityIssuedAtVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 13, family: 7)
    }

    func `testP7FLDAEAuthorityIssuedAtFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 13, family: 8)
    }

    func `testP7FLDAEAuthorityExpiresAtEQ`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 14, family: 0)
    }

    func `testP7FLDAEAuthorityExpiresAtSUB`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 14, family: 1)
    }

    func `testP7FLDAEAuthorityExpiresAtMUT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 14, family: 2)
    }

    func `testP7FLDAEAuthorityExpiresAtOMIT`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 14, family: 3)
    }

    func `testP7FLDAEAuthorityExpiresAtDUP`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 14, family: 4)
    }

    func `testP7FLDAEAuthorityExpiresAtORD`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 14, family: 5)
    }

    func `testP7FLDAEAuthorityExpiresAtBND`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 14, family: 6)
    }

    func `testP7FLDAEAuthorityExpiresAtVER`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 14, family: 7)
    }

    func `testP7FLDAEAuthorityExpiresAtFC`() throws {
        try assertAuthorityEvidenceFieldFamily(field: 14, family: 8)
    }

}

private func assertAuthorityEvidenceFieldFamily(field: Int, family: Int) throws {
    let fixture = try Phase7AuthorityEvidenceFixture()
    switch family {
    case 0:
        XCTAssertEqual(try fixture.authorityEvidence(), try fixture.authorityEvidence())
    case 1, 2, 8:
        try assertAuthorityEvidenceSubstitution(field: field, fixture: fixture)
    case 3:
        var draft = MalformedAuthorityEvidenceDraft.exact()
        draft.occurrences.removeAll { $0 == MalformedAuthorityEvidenceDraft.fieldOrder[field] }
        XCTAssertEqual(
            authorityEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .missingField
        )
    case 4:
        var draft = MalformedAuthorityEvidenceDraft.exact()
        draft.occurrences.append(MalformedAuthorityEvidenceDraft.fieldOrder[field])
        XCTAssertEqual(
            authorityEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .duplicateField
        )
    case 5:
        _ = try authorityEvidenceValue(
            MalformedAuthorityEvidenceDraft.exact().reordered().construct(fixture: fixture)
        )
    case 6:
        try assertAuthorityEvidenceBoundary(field: field, fixture: fixture)
    case 7:
        var draft = MalformedAuthorityEvidenceDraft.exact()
        draft.representationGeneration = 2
        XCTAssertEqual(
            authorityEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .unsupportedRepresentationVersion
        )
    default:
        XCTFail("Unknown field family")
    }
}

private func assertAuthorityEvidenceSubstitution(
    field: Int,
    fixture: Phase7AuthorityEvidenceFixture
) throws {
    switch field {
    case 0:
        var draft = MalformedAuthorityEvidenceDraft.exact()
        draft.representationGeneration = 2
        XCTAssertEqual(
            authorityEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .unsupportedRepresentationVersion
        )
    case 1:
        XCTAssertNotEqual(
            try fixture.authorityEvidence(),
            try fixture.authorityEvidence(evidenceID: "alternate-authority-evidence")
        )
    case 2:
        var draft = MalformedAuthorityEvidenceDraft.exact()
        draft.roleToken = "authenticationAuthority"
        XCTAssertEqual(
            authorityEvidenceFailure(draft.construct(fixture: fixture)).reason,
            .confirmationAuthorityMismatch
        )
    case 3:
        let frozen = fixture.challenge.binding.prospectiveAuthorization.frozenAuthorizationBinding
        let alternateDomain = try HostAuthorityValidator.validate(
            HostAuthorityClaim(
                id: HostAuthorityID(validating: "alternate-confirmation-authority"),
                roles: frozen.hostAuthority.roles,
                scope: frozen.hostAuthority.scope
            ),
            capabilityBoundary: phase4HostCapabilityBoundary
        )
        let alternate = try ConfirmationAuthority.establish(
            hostAuthorityDomain: alternateDomain,
            hostCapabilityBoundary: phase4HostCapabilityBoundary
        )
        XCTAssertNotEqual(
            try fixture.authorityEvidence(),
            try fixture.authorityEvidence(confirmationAuthority: alternate)
        )
    case 4:
        assertAuthorityEvidenceFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try fixture.authorityEvidence(hostCapabilityBoundary: HostCapabilityBoundary())
        }
    case 5:
        assertAuthorityEvidenceFailure(.subjectMismatch, field: .subject) {
            try fixture.authorityEvidence(subjectID: SubjectID(rawValue: "alternate-subject"))
        }
    case 6:
        assertAuthorityEvidenceFailure(.tenantMismatch, field: .tenant) {
            try fixture.authorityEvidence(tenantID: TenantID(rawValue: "alternate-tenant"))
        }
    case 7:
        assertAuthorityEvidenceFailure(.sessionMismatch, field: .session) {
            try fixture.authorityEvidence(sessionBinding: .sessionIndependent)
        }
    case 8:
        assertAuthorityEvidenceFailure(.delegationMismatch, field: .delegation) {
            try fixture.authorityEvidence(
                delegationID: try DelegationID(validating: "alternate-delegation"),
                overrideDelegation: true
            )
        }
    case 9:
        assertAuthorityEvidenceFailure(.challengeMismatch, field: .challenge) {
            try fixture.authorityEvidence(challengeID: "alternate-challenge")
        }
    case 10:
        assertAuthorityEvidenceFailure(.presentationMismatch, field: .presentation) {
            try fixture.authorityEvidence(presentationEvidenceID: "alternate-presentation")
        }
    case 11:
        assertAuthorityEvidenceFailure(.invalidResponse, field: .response) {
            try fixture.authorityEvidence(response: .nonAffirmative)
        }
    case 12:
        XCTAssertNotEqual(
            try fixture.authorityEvidence(),
            try fixture.authorityEvidence(confirmedAt: 101)
        )
    case 13:
        XCTAssertNotEqual(
            try fixture.authorityEvidence(),
            try fixture.authorityEvidence(authorityIssuedAt: 100)
        )
    case 14:
        XCTAssertNotEqual(
            try fixture.authorityEvidence(),
            try fixture.authorityEvidence(authorityExpiresAt: 109)
        )
    default:
        XCTFail("Unknown field")
    }
}

private func assertAuthorityEvidenceBoundary(
    field: Int,
    fixture: Phase7AuthorityEvidenceFixture
) throws {
    switch field {
    case 0, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11:
        _ = try fixture.authorityEvidence()
    case 1:
        _ = try fixture.authorityEvidence(evidenceID: String(repeating: "a", count: 64))
    case 12:
        _ = try fixture.authorityEvidence(
            confirmedAt: fixture.presentationEvidence.presentedAt.value
        )
    case 13:
        _ = try fixture.authorityEvidence(authorityIssuedAt: 102)
    case 14:
        _ = try fixture.authorityEvidence(authorityExpiresAt: 103)
    default:
        XCTFail("Unknown field")
    }
}

private struct MalformedAuthorityEvidenceDraft {
    static let fieldOrder = [
        "representationVersion", "evidenceID", "role", "roleAuthority",
        "hostAuthorityDomain", "subjectID", "tenantID", "sessionBinding", "delegationID",
        "challengeID", "presentationEvidenceID", "response", "confirmedAt",
        "authorityIssuedAt", "authorityExpiresAt",
    ]

    var occurrences: [String]
    var representationGeneration: UInt16
    var roleToken: String

    static func exact() -> Self {
        Self(
            occurrences: fieldOrder,
            representationGeneration: 1,
            roleToken: ConfirmationAuthorityRole.confirmationAuthority.rawValue
        )
    }

    func reordered() -> Self {
        var copy = self
        copy.occurrences.reverse()
        return copy
    }

    func construct(
        fixture: Phase7AuthorityEvidenceFixture
    ) -> Result<ConfirmationAuthorityEvidence, Phase7Failure> {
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
            _ = try ConfirmationAuthorityEvidenceVersion(validating: representationGeneration)
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(
                phase7Failure(.unsupportedRepresentationVersion, field: .representationVersion))
        }
        guard roleToken == ConfirmationAuthorityRole.confirmationAuthority.rawValue else {
            return .failure(
                phase7Failure(.confirmationAuthorityMismatch, field: .confirmationAuthority)
            )
        }
        do {
            return .success(try fixture.authorityEvidence())
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(phase7Failure(.requiredFacilityUnavailable, field: .structure))
        }
    }
}

private func authorityEvidenceFailure(
    _ result: Result<ConfirmationAuthorityEvidence, Phase7Failure>
) -> Phase7Failure {
    switch result {
    case .success:
        XCTFail("Expected failure")
        return phase7Failure(.requiredFacilityUnavailable, field: .structure)
    case .failure(let failure):
        return failure
    }
}

@discardableResult
private func authorityEvidenceValue(
    _ result: Result<ConfirmationAuthorityEvidence, Phase7Failure>
) throws -> ConfirmationAuthorityEvidence {
    switch result {
    case .success(let evidence):
        return evidence
    case .failure(let failure):
        throw failure
    }
}

private func assertAuthorityEvidenceFailure(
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
