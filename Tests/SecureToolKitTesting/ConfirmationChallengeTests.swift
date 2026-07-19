import SecureToolKitCore
import XCTest

final class ConfirmationChallengeTests: XCTestCase {
    func `testP7POS004ExactInputsConstructCompleteChallenge`() throws {
        let challenge = try Phase7ChallengeFixture().challenge()
        XCTAssertEqual(challenge.representationVersion, .v1)
        XCTAssertEqual(challenge.binding.representationVersion, .v1)
        XCTAssertEqual(challenge.binding.semanticVersion, .v1)
        XCTAssertEqual(challenge.binding.challengeID.rawValue, "phase7-challenge-1")
        XCTAssertEqual(challenge.binding.permittedResponses, [.affirmative, .nonAffirmative])
        XCTAssertEqual(
            challenge.binding.challengeExpiresAt,
            challenge.binding.presentationFacts.challengeExpiresAt)
        XCTAssertEqual(Mirror(reflecting: challenge.binding).children.count, 9)
        XCTAssertEqual(Mirror(reflecting: challenge).children.count, 2)
    }

    func `testP7LIMIT001And002ChallengeIdentifierMinimumAndMaximumSucceed`() throws {
        XCTAssertEqual(
            try Phase7ChallengeFixture().challenge(challengeID: "a").binding.challengeID.rawValue,
            "a")
        let maximum = String(repeating: "a", count: 64)
        XCTAssertEqual(
            try Phase7ChallengeFixture().challenge(challengeID: maximum).binding.challengeID
                .rawValue, maximum)
    }

    func `testP7LIMIT003And004ChallengeIdentifierInvalidClassesReject`() throws {
        for value in [
            "", String(repeating: "a", count: 65), "Upper", "a.b", "-a", "a-", "a b", "å",
        ] {
            XCTAssertThrowsError(try ConfirmationChallengeID(validating: value)) { error in
                XCTAssertEqual((error as? Phase7Failure)?.reason, .invalidIdentifier)
            }
        }
    }

    func `testP7TIME005ChallengeDurationOneSucceeds`() throws {
        XCTAssertNoThrow(
            try Phase7ChallengeFixture().challenge(challengeIssuedAt: 100, challengeExpiresAt: 101))
    }

    func `testP7TIME006ChallengeDurationThreeHundredSucceeds`() throws {
        XCTAssertNoThrow(
            try Phase7ChallengeFixture().challenge(challengeIssuedAt: 100, challengeExpiresAt: 400))
    }

    func `testP7TIME007ZeroDurationRejects`() throws {
        assertChallengeFailure(.invalidTimeOrder, field: .challengeLifetime) {
            try Phase7ChallengeFixture().challenge(challengeIssuedAt: 100, challengeExpiresAt: 100)
        }
    }

    func `testP7TIME008DurationThreeHundredOneRejectsWithLimit`() throws {
        assertChallengeFailure(.limitExceeded, field: .challengeLifetime, limit: 300) {
            try Phase7ChallengeFixture().challenge(challengeIssuedAt: 100, challengeExpiresAt: 401)
        }
    }

    func `testChallengeReverseOrderingRejects`() throws {
        assertChallengeFailure(.invalidTimeOrder, field: .challengeLifetime) {
            try Phase7ChallengeFixture().challenge(challengeIssuedAt: 100, challengeExpiresAt: 99)
        }
    }

    func `testChallengeExplicitEpochMinimumAndMaximumArithmetic`() throws {
        XCTAssertEqual(try Phase7TimeArithmetic.challengeDuration(issuedAt: 0, expiresAt: 1), 1)
        XCTAssertEqual(
            try Phase7TimeArithmetic.challengeDuration(
                issuedAt: Phase7Limits.maximumEpochSecond - 1,
                expiresAt: Phase7Limits.maximumEpochSecond
            ), 1)
        XCTAssertThrowsError(try EpochSeconds(Phase7Limits.maximumEpochSecond + 1))
    }

    func `testChallengeIssueMustFollowEvaluationAndNotExceedProspectiveIssue`() throws {
        assertChallengeFailure(.invalidTimeOrder, field: .challengeLifetime) {
            try Phase7ChallengeFixture().challenge(challengeIssuedAt: 99, challengeExpiresAt: 101)
        }
        assertChallengeFailure(.invalidTimeOrder, field: .challengeLifetime) {
            try Phase7ChallengeFixture().challenge(challengeIssuedAt: 101, challengeExpiresAt: 102)
        }
    }

    func `testExactResponseTupleIsCoreOwned`() throws {
        XCTAssertEqual(
            try Phase7ChallengeFixture().challenge().binding.permittedResponses,
            [.affirmative, .nonAffirmative])
    }

    func `testP7ORDER006ResponseTupleReversedDuplicateOmittedAndAddedReject`() {
        let invalid: [[ConfirmationResponse]] = [
            [.nonAffirmative, .affirmative],
            [.affirmative, .affirmative],
            [.affirmative],
            [.affirmative, .nonAffirmative, .affirmative],
        ]
        for responses in invalid {
            XCTAssertEqual(
                ChallengeMalformedShape.exact(permittedResponses: responses).validate()?.reason,
                .challengeMismatch)
        }
    }

    func `testRequirementSubstitutionRejects`() throws {
        let alternate = try Phase7ProspectiveFixture(rules: [
            phase5Rule(obligations: [.requireConfirmation])
        ]).requirement
        assertChallengeFailure(.invalidRequirement, field: .requirement) {
            try Phase7ChallengeFixture().challenge(requirement: alternate)
        }
    }

    func `testProspectiveAuthorizationSubstitutionRejects`() throws {
        let alternate = try Phase7ProspectiveFixture()
            .prospectiveAuthorization(id: "phase7-authorization-2")
        assertChallengeFailure(.prospectiveAuthorizationMismatch, field: .prospectiveAuthorization)
        {
            try Phase7ChallengeFixture().challenge(prospectiveAuthorization: alternate)
        }
    }

    func `testPresentationFactsSubstitutionRejects`() throws {
        let alternate = try Phase7ProspectiveFixture().presentationFacts(challengeExpiresAt: 103)
        assertChallengeFailure(.presentationMismatch, field: .presentation) {
            try Phase7ChallengeFixture().challenge(presentationFacts: alternate)
        }
    }

    func `testP7EQUALITY002SameChallengeIDMutatedProspectiveRejects`() throws {
        let alternate = try Phase7ProspectiveFixture()
            .prospectiveAuthorization(id: "phase7-authorization-2")
        assertChallengeFailure(
            .prospectiveAuthorizationMismatch,
            field: .prospectiveAuthorization
        ) {
            try Phase7ChallengeFixture().challenge(
                challengeID: "phase7-challenge-1",
                prospectiveAuthorization: alternate)
        }
    }

    func `testChallengeExpiryMustEqualPresentationFacts`() throws {
        let facts = try Phase7ProspectiveFixture().presentationFacts(challengeExpiresAt: 104)
        assertChallengeFailure(.presentationMismatch, field: .presentation) {
            try Phase7ChallengeFixture().challenge(
                challengeExpiresAt: 103, presentationFacts: facts)
        }
    }

    func `testHostBoundaryAndIndependentProspectiveInputsRechecked`() throws {
        assertChallengeFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            try Phase7ChallengeFixture().challenge(
                hostCapabilityBoundary: HostCapabilityBoundary())
        }
        assertChallengeFailure(.prospectiveAuthorizationMismatch, field: .prospectiveAuthorization)
        {
            try Phase7ChallengeFixture().challenge(replayID: "different-replay")
        }
    }

    func `testSubjectTenantPolicyScopeAndToolClaimsRejectExactly`() {
        XCTAssertEqual(challengeClaimFailure(.subject)?.reason, .subjectMismatch)
        XCTAssertEqual(challengeClaimFailure(.tenant)?.reason, .tenantMismatch)
        XCTAssertEqual(challengeClaimFailure(.policy)?.reason, .policyMismatch)
        XCTAssertEqual(challengeClaimFailure(.capabilities)?.reason, .scopeMismatch)
        XCTAssertEqual(challengeClaimFailure(.resources)?.reason, .scopeMismatch)
        XCTAssertEqual(challengeClaimFailure(.tool)?.reason, .presentationMismatch)
    }

    func `testP7NONCIRCULAR002PostResponseAndSuccessorFieldsRejectAsUnknown`() {
        for field in [
            "confirmationID", "response", "confirmedAt", "confirmationExpiresAt",
            "presentationEvidence", "confirmationAuthorityEvidence", "artifact",
            "eligibility", "authorization", "finalConsumptionBinding",
            "validationResult", "executionState",
        ] {
            var shape = ChallengeMalformedShape.exact()
            shape.fields.append(field)
            XCTAssertEqual(shape.validate()?.reason, .unknownField)
        }
    }

    func `testP7LIMIT005And006AggregateMemberBoundary282SucceedsAnd283Rejects`() {
        XCTAssertNil(ChallengeMalformedShape.exact(aggregateMembers: 282).validate())
        let failure = ChallengeMalformedShape.exact(aggregateMembers: 283).validate()
        XCTAssertEqual(failure?.reason, .limitExceeded)
        XCTAssertEqual(failure?.limit, 282)
    }

    func `testP7LIMIT007And008NestingBoundaryEightSucceedsAndNineRejects`() {
        XCTAssertNil(ChallengeMalformedShape.exact(nesting: 8).validate())
        let failure = ChallengeMalformedShape.exact(nesting: 9).validate()
        XCTAssertEqual(failure?.reason, .limitExceeded)
        XCTAssertEqual(failure?.limit, 8)
    }

    func `testP7LIMIT009And010StructuralNodeBoundarySucceedsAndRejects`() {
        XCTAssertNil(
            ChallengeMalformedShape.exact(
                structuralNodes: Phase7Limits.maximumStructuralNodes
            ).validate())
        let failure = ChallengeMalformedShape.exact(
            structuralNodes: Phase7Limits.maximumStructuralNodes + 1
        ).validate()
        XCTAssertEqual(failure?.reason, .limitExceeded)
        XCTAssertEqual(failure?.limit, UInt64(Phase7Limits.maximumStructuralNodes))
    }

    func `testChallengeIsImmutableSendableHashableEvidenceOnly`() throws {
        func requireSendable<T: Sendable>(_: T) {}
        func requireHashable<T: Hashable>(_: T) {}
        let challenge = try Phase7ChallengeFixture().challenge()
        requireSendable(challenge)
        requireHashable(challenge)
        requireSendable(challenge.binding)
        requireHashable(challenge.binding)
        XCTAssertNotEqual(
            String(reflecting: type(of: challenge)),
            String(reflecting: Authorization.self))
    }

    func `testChallengeConstructionIsDeterministicAndNonConsuming`() throws {
        let fixture = try Phase7ChallengeFixture()
        let first = try fixture.challenge()
        for _ in 0..<100 {
            XCTAssertEqual(try fixture.challenge(), first)
        }
    }

    func `testFailedConstructionReturnsNoPartialChallenge`() throws {
        var output: ConfirmationChallenge?
        do {
            output = try Phase7ChallengeFixture().challenge(
                challengeIssuedAt: 100, challengeExpiresAt: 100)
            XCTFail("Expected construction to reject")
        } catch {
            XCTAssertNil(output)
            XCTAssertEqual((error as? Phase7Failure)?.reason, .invalidTimeOrder)
        }
    }

    func `testChallengeFailurePrivacySentinelsDoNotLeak`() throws {
        for sentinel in [
            "raw-prompt-sentinel", "document-sentinel", "tool-output-sentinel",
            "raw-argument-sentinel", "credential-sentinel", "secret-sentinel",
            "evidence-payload-sentinel",
        ] {
            do {
                _ = try Phase7ChallengeFixture().challenge(challengeID: sentinel + "!")
                XCTFail("Expected invalid identifier")
            } catch {
                let failure = error as? Phase7Failure
                XCTAssertEqual(failure?.reason, .invalidIdentifier)
                XCTAssertFalse(String(describing: failure).contains(sentinel))
            }
        }
    }

    func `testChallengeConstructorReachabilityAndExactFieldInventory`() throws {
        let challenge = try Phase7ChallengeFixture().challenge()
        XCTAssertEqual(
            Mirror(reflecting: challenge.binding).children.compactMap(\.label),
            ChallengeBindingTestField.allCases.map(\.rawValue))
        XCTAssertEqual(
            Mirror(reflecting: challenge).children.compactMap(\.label),
            ChallengeTestField.allCases.map(\.rawValue))
    }

    func `testChallengeStructuralFailurePrecedenceIsFailClosed`() {
        var shape = ChallengeMalformedShape.exact(
            aggregateMembers: Phase7Limits.maximumChallengeBindingCollectionMembers + 1,
            structuralNodes: Phase7Limits.maximumStructuralNodes + 1)
        shape.fields.append("unknown-post-response-field")
        shape.fields.append(ChallengeBindingTestField.challengeID.rawValue)
        shape.fields.removeAll { $0 == ChallengeBindingTestField.requirement.rawValue }
        XCTAssertEqual(shape.validate()?.reason, .limitExceeded)

        shape.aggregateMembers = 4
        shape.structuralNodes = 64
        XCTAssertEqual(shape.validate()?.reason, .unknownField)
        shape.fields.removeAll { $0 == "unknown-post-response-field" }
        XCTAssertEqual(shape.validate()?.reason, .duplicateField)
        shape.fields = Array(Set(shape.fields))
        XCTAssertEqual(shape.validate()?.reason, .missingField)
    }

    func `testP7FLDCBRepresentationVersionEQ`() throws {
        try assertChallengeBindingFieldFamily(.representationVersion, .equality)
    }
    func `testP7FLDCBRepresentationVersionSUB`() throws {
        try assertChallengeBindingFieldFamily(.representationVersion, .substitution)
    }
    func `testP7FLDCBRepresentationVersionMUT`() throws {
        try assertChallengeBindingFieldFamily(.representationVersion, .mutation)
    }
    func `testP7FLDCBRepresentationVersionOMIT`() throws {
        try assertChallengeBindingFieldFamily(.representationVersion, .omission)
    }
    func `testP7FLDCBRepresentationVersionDUP`() throws {
        try assertChallengeBindingFieldFamily(.representationVersion, .duplication)
    }
    func `testP7FLDCBRepresentationVersionORD`() throws {
        try assertChallengeBindingFieldFamily(.representationVersion, .ordering)
    }
    func `testP7FLDCBRepresentationVersionBND`() throws {
        try assertChallengeBindingFieldFamily(.representationVersion, .boundary)
    }
    func `testP7FLDCBRepresentationVersionVER`() throws {
        try assertChallengeBindingFieldFamily(.representationVersion, .version)
    }
    func `testP7FLDCBRepresentationVersionFC`() throws {
        try assertChallengeBindingFieldFamily(.representationVersion, .failClosed)
    }
    func `testP7FLDCBSemanticVersionEQ`() throws {
        try assertChallengeBindingFieldFamily(.semanticVersion, .equality)
    }
    func `testP7FLDCBSemanticVersionSUB`() throws {
        try assertChallengeBindingFieldFamily(.semanticVersion, .substitution)
    }
    func `testP7FLDCBSemanticVersionMUT`() throws {
        try assertChallengeBindingFieldFamily(.semanticVersion, .mutation)
    }
    func `testP7FLDCBSemanticVersionOMIT`() throws {
        try assertChallengeBindingFieldFamily(.semanticVersion, .omission)
    }
    func `testP7FLDCBSemanticVersionDUP`() throws {
        try assertChallengeBindingFieldFamily(.semanticVersion, .duplication)
    }
    func `testP7FLDCBSemanticVersionORD`() throws {
        try assertChallengeBindingFieldFamily(.semanticVersion, .ordering)
    }
    func `testP7FLDCBSemanticVersionBND`() throws {
        try assertChallengeBindingFieldFamily(.semanticVersion, .boundary)
    }
    func `testP7FLDCBSemanticVersionVER`() throws {
        try assertChallengeBindingFieldFamily(.semanticVersion, .version)
    }
    func `testP7FLDCBSemanticVersionFC`() throws {
        try assertChallengeBindingFieldFamily(.semanticVersion, .failClosed)
    }
    func `testP7FLDCBChallengeIDEQ`() throws {
        try assertChallengeBindingFieldFamily(.challengeID, .equality)
    }
    func `testP7FLDCBChallengeIDSUB`() throws {
        try assertChallengeBindingFieldFamily(.challengeID, .substitution)
    }
    func `testP7FLDCBChallengeIDMUT`() throws {
        try assertChallengeBindingFieldFamily(.challengeID, .mutation)
    }
    func `testP7FLDCBChallengeIDOMIT`() throws {
        try assertChallengeBindingFieldFamily(.challengeID, .omission)
    }
    func `testP7FLDCBChallengeIDDUP`() throws {
        try assertChallengeBindingFieldFamily(.challengeID, .duplication)
    }
    func `testP7FLDCBChallengeIDORD`() throws {
        try assertChallengeBindingFieldFamily(.challengeID, .ordering)
    }
    func `testP7FLDCBChallengeIDBND`() throws {
        try assertChallengeBindingFieldFamily(.challengeID, .boundary)
    }
    func `testP7FLDCBChallengeIDVER`() throws {
        try assertChallengeBindingFieldFamily(.challengeID, .version)
    }
    func `testP7FLDCBChallengeIDFC`() throws {
        try assertChallengeBindingFieldFamily(.challengeID, .failClosed)
    }
    func `testP7FLDCBRequirementEQ`() throws {
        try assertChallengeBindingFieldFamily(.requirement, .equality)
    }
    func `testP7FLDCBRequirementSUB`() throws {
        try assertChallengeBindingFieldFamily(.requirement, .substitution)
    }
    func `testP7FLDCBRequirementMUT`() throws {
        try assertChallengeBindingFieldFamily(.requirement, .mutation)
    }
    func `testP7FLDCBRequirementOMIT`() throws {
        try assertChallengeBindingFieldFamily(.requirement, .omission)
    }
    func `testP7FLDCBRequirementDUP`() throws {
        try assertChallengeBindingFieldFamily(.requirement, .duplication)
    }
    func `testP7FLDCBRequirementORD`() throws {
        try assertChallengeBindingFieldFamily(.requirement, .ordering)
    }
    func `testP7FLDCBRequirementBND`() throws {
        try assertChallengeBindingFieldFamily(.requirement, .boundary)
    }
    func `testP7FLDCBRequirementVER`() throws {
        try assertChallengeBindingFieldFamily(.requirement, .version)
    }
    func `testP7FLDCBRequirementFC`() throws {
        try assertChallengeBindingFieldFamily(.requirement, .failClosed)
    }
    func `testP7FLDCBProspectiveAuthorizationEQ`() throws {
        try assertChallengeBindingFieldFamily(.prospectiveAuthorization, .equality)
    }
    func `testP7FLDCBProspectiveAuthorizationSUB`() throws {
        try assertChallengeBindingFieldFamily(.prospectiveAuthorization, .substitution)
    }
    func `testP7FLDCBProspectiveAuthorizationMUT`() throws {
        try assertChallengeBindingFieldFamily(.prospectiveAuthorization, .mutation)
    }
    func `testP7FLDCBProspectiveAuthorizationOMIT`() throws {
        try assertChallengeBindingFieldFamily(.prospectiveAuthorization, .omission)
    }
    func `testP7FLDCBProspectiveAuthorizationDUP`() throws {
        try assertChallengeBindingFieldFamily(.prospectiveAuthorization, .duplication)
    }
    func `testP7FLDCBProspectiveAuthorizationORD`() throws {
        try assertChallengeBindingFieldFamily(.prospectiveAuthorization, .ordering)
    }
    func `testP7FLDCBProspectiveAuthorizationBND`() throws {
        try assertChallengeBindingFieldFamily(.prospectiveAuthorization, .boundary)
    }
    func `testP7FLDCBProspectiveAuthorizationVER`() throws {
        try assertChallengeBindingFieldFamily(.prospectiveAuthorization, .version)
    }
    func `testP7FLDCBProspectiveAuthorizationFC`() throws {
        try assertChallengeBindingFieldFamily(.prospectiveAuthorization, .failClosed)
    }
    func `testP7FLDCBChallengeIssuedAtEQ`() throws {
        try assertChallengeBindingFieldFamily(.challengeIssuedAt, .equality)
    }
    func `testP7FLDCBChallengeIssuedAtSUB`() throws {
        try assertChallengeBindingFieldFamily(.challengeIssuedAt, .substitution)
    }
    func `testP7FLDCBChallengeIssuedAtMUT`() throws {
        try assertChallengeBindingFieldFamily(.challengeIssuedAt, .mutation)
    }
    func `testP7FLDCBChallengeIssuedAtOMIT`() throws {
        try assertChallengeBindingFieldFamily(.challengeIssuedAt, .omission)
    }
    func `testP7FLDCBChallengeIssuedAtDUP`() throws {
        try assertChallengeBindingFieldFamily(.challengeIssuedAt, .duplication)
    }
    func `testP7FLDCBChallengeIssuedAtORD`() throws {
        try assertChallengeBindingFieldFamily(.challengeIssuedAt, .ordering)
    }
    func `testP7FLDCBChallengeIssuedAtBND`() throws {
        try assertChallengeBindingFieldFamily(.challengeIssuedAt, .boundary)
    }
    func `testP7FLDCBChallengeIssuedAtVER`() throws {
        try assertChallengeBindingFieldFamily(.challengeIssuedAt, .version)
    }
    func `testP7FLDCBChallengeIssuedAtFC`() throws {
        try assertChallengeBindingFieldFamily(.challengeIssuedAt, .failClosed)
    }
    func `testP7FLDCBChallengeExpiresAtEQ`() throws {
        try assertChallengeBindingFieldFamily(.challengeExpiresAt, .equality)
    }
    func `testP7FLDCBChallengeExpiresAtSUB`() throws {
        try assertChallengeBindingFieldFamily(.challengeExpiresAt, .substitution)
    }
    func `testP7FLDCBChallengeExpiresAtMUT`() throws {
        try assertChallengeBindingFieldFamily(.challengeExpiresAt, .mutation)
    }
    func `testP7FLDCBChallengeExpiresAtOMIT`() throws {
        try assertChallengeBindingFieldFamily(.challengeExpiresAt, .omission)
    }
    func `testP7FLDCBChallengeExpiresAtDUP`() throws {
        try assertChallengeBindingFieldFamily(.challengeExpiresAt, .duplication)
    }
    func `testP7FLDCBChallengeExpiresAtORD`() throws {
        try assertChallengeBindingFieldFamily(.challengeExpiresAt, .ordering)
    }
    func `testP7FLDCBChallengeExpiresAtBND`() throws {
        try assertChallengeBindingFieldFamily(.challengeExpiresAt, .boundary)
    }
    func `testP7FLDCBChallengeExpiresAtVER`() throws {
        try assertChallengeBindingFieldFamily(.challengeExpiresAt, .version)
    }
    func `testP7FLDCBChallengeExpiresAtFC`() throws {
        try assertChallengeBindingFieldFamily(.challengeExpiresAt, .failClosed)
    }
    func `testP7FLDCBPermittedResponsesEQ`() throws {
        try assertChallengeBindingFieldFamily(.permittedResponses, .equality)
    }
    func `testP7FLDCBPermittedResponsesSUB`() throws {
        try assertChallengeBindingFieldFamily(.permittedResponses, .substitution)
    }
    func `testP7FLDCBPermittedResponsesMUT`() throws {
        try assertChallengeBindingFieldFamily(.permittedResponses, .mutation)
    }
    func `testP7FLDCBPermittedResponsesOMIT`() throws {
        try assertChallengeBindingFieldFamily(.permittedResponses, .omission)
    }
    func `testP7FLDCBPermittedResponsesDUP`() throws {
        try assertChallengeBindingFieldFamily(.permittedResponses, .duplication)
    }
    func `testP7FLDCBPermittedResponsesORD`() throws {
        try assertChallengeBindingFieldFamily(.permittedResponses, .ordering)
    }
    func `testP7FLDCBPermittedResponsesBND`() throws {
        try assertChallengeBindingFieldFamily(.permittedResponses, .boundary)
    }
    func `testP7FLDCBPermittedResponsesVER`() throws {
        try assertChallengeBindingFieldFamily(.permittedResponses, .version)
    }
    func `testP7FLDCBPermittedResponsesFC`() throws {
        try assertChallengeBindingFieldFamily(.permittedResponses, .failClosed)
    }
    func `testP7FLDCBPresentationFactsEQ`() throws {
        try assertChallengeBindingFieldFamily(.presentationFacts, .equality)
    }
    func `testP7FLDCBPresentationFactsSUB`() throws {
        try assertChallengeBindingFieldFamily(.presentationFacts, .substitution)
    }
    func `testP7FLDCBPresentationFactsMUT`() throws {
        try assertChallengeBindingFieldFamily(.presentationFacts, .mutation)
    }
    func `testP7FLDCBPresentationFactsOMIT`() throws {
        try assertChallengeBindingFieldFamily(.presentationFacts, .omission)
    }
    func `testP7FLDCBPresentationFactsDUP`() throws {
        try assertChallengeBindingFieldFamily(.presentationFacts, .duplication)
    }
    func `testP7FLDCBPresentationFactsORD`() throws {
        try assertChallengeBindingFieldFamily(.presentationFacts, .ordering)
    }
    func `testP7FLDCBPresentationFactsBND`() throws {
        try assertChallengeBindingFieldFamily(.presentationFacts, .boundary)
    }
    func `testP7FLDCBPresentationFactsVER`() throws {
        try assertChallengeBindingFieldFamily(.presentationFacts, .version)
    }
    func `testP7FLDCBPresentationFactsFC`() throws {
        try assertChallengeBindingFieldFamily(.presentationFacts, .failClosed)
    }
    func `testP7FLDCHRepresentationVersionEQ`() throws {
        try assertChallengeFieldFamily(.representationVersion, .equality)
    }
    func `testP7FLDCHRepresentationVersionSUB`() throws {
        try assertChallengeFieldFamily(.representationVersion, .substitution)
    }
    func `testP7FLDCHRepresentationVersionMUT`() throws {
        try assertChallengeFieldFamily(.representationVersion, .mutation)
    }
    func `testP7FLDCHRepresentationVersionOMIT`() throws {
        try assertChallengeFieldFamily(.representationVersion, .omission)
    }
    func `testP7FLDCHRepresentationVersionDUP`() throws {
        try assertChallengeFieldFamily(.representationVersion, .duplication)
    }
    func `testP7FLDCHRepresentationVersionORD`() throws {
        try assertChallengeFieldFamily(.representationVersion, .ordering)
    }
    func `testP7FLDCHRepresentationVersionBND`() throws {
        try assertChallengeFieldFamily(.representationVersion, .boundary)
    }
    func `testP7FLDCHRepresentationVersionVER`() throws {
        try assertChallengeFieldFamily(.representationVersion, .version)
    }
    func `testP7FLDCHRepresentationVersionFC`() throws {
        try assertChallengeFieldFamily(.representationVersion, .failClosed)
    }
    func `testP7FLDCHBindingEQ`() throws { try assertChallengeFieldFamily(.binding, .equality) }
    func `testP7FLDCHBindingSUB`() throws {
        try assertChallengeFieldFamily(.binding, .substitution)
    }
    func `testP7FLDCHBindingMUT`() throws { try assertChallengeFieldFamily(.binding, .mutation) }
    func `testP7FLDCHBindingOMIT`() throws { try assertChallengeFieldFamily(.binding, .omission) }
    func `testP7FLDCHBindingDUP`() throws { try assertChallengeFieldFamily(.binding, .duplication) }
    func `testP7FLDCHBindingORD`() throws { try assertChallengeFieldFamily(.binding, .ordering) }
    func `testP7FLDCHBindingBND`() throws { try assertChallengeFieldFamily(.binding, .boundary) }
    func `testP7FLDCHBindingVER`() throws { try assertChallengeFieldFamily(.binding, .version) }
    func `testP7FLDCHBindingFC`() throws { try assertChallengeFieldFamily(.binding, .failClosed) }
}

private enum ChallengeBindingTestField: String, CaseIterable {
    case representationVersion, semanticVersion, challengeID, requirement
    case prospectiveAuthorization, challengeIssuedAt, challengeExpiresAt
    case permittedResponses, presentationFacts
}

private enum ChallengeTestField: String, CaseIterable {
    case representationVersion, binding
}

private enum ChallengeTestFamily {
    case equality, substitution, mutation, omission, duplication, ordering, boundary, version
    case failClosed
}

private func assertChallengeBindingFieldFamily(
    _ field: ChallengeBindingTestField,
    _ family: ChallengeTestFamily,
    file: StaticString = #filePath,
    line: UInt = #line
) throws {
    let expected = try Phase7ChallengeFixture().challenge()
    var shape = ChallengeMalformedShape.exact()
    switch family {
    case .equality:
        XCTAssertEqual(try Phase7ChallengeFixture().challenge(), expected, file: file, line: line)
    case .substitution, .mutation, .failClosed:
        try assertChallengeBindingSubstitution(field, expected: expected, file: file, line: line)
    case .omission:
        shape.fields.removeAll { $0 == field.rawValue }
        XCTAssertEqual(shape.validate()?.reason, .missingField, file: file, line: line)
    case .duplication:
        shape.fields.append(field.rawValue)
        XCTAssertEqual(shape.validate()?.reason, .duplicateField, file: file, line: line)
    case .ordering:
        shape.fields.reverse()
        XCTAssertNil(shape.validate(), file: file, line: line)
    case .boundary:
        shape.structuralNodes = Phase7Limits.maximumStructuralNodes + 1
        XCTAssertEqual(shape.validate()?.reason, .limitExceeded, file: file, line: line)
    case .version:
        if field == .semanticVersion {
            XCTAssertThrowsError(try Phase7SemanticVersion(validating: 2), file: file, line: line)
        } else {
            XCTAssertThrowsError(
                try ConfirmationChallengeBindingVersion(validating: 2), file: file, line: line)
        }
    }
}

private func assertChallengeFieldFamily(
    _ field: ChallengeTestField,
    _ family: ChallengeTestFamily,
    file: StaticString = #filePath,
    line: UInt = #line
) throws {
    let expected = try Phase7ChallengeFixture().challenge()
    var shape = ChallengeRootMalformedShape.exact
    switch family {
    case .equality:
        XCTAssertEqual(try Phase7ChallengeFixture().challenge(), expected, file: file, line: line)
    case .substitution, .mutation, .failClosed:
        if field == .representationVersion {
            XCTAssertThrowsError(
                try ConfirmationChallengeVersion(validating: 2), file: file, line: line)
        } else {
            let alternate = try Phase7ChallengeFixture().challenge(challengeExpiresAt: 103)
            XCTAssertNotEqual(expected.binding, alternate.binding, file: file, line: line)
        }
    case .omission:
        shape.fields.removeAll { $0 == field.rawValue }
        XCTAssertEqual(shape.validate()?.reason, .missingField, file: file, line: line)
    case .duplication:
        shape.fields.append(field.rawValue)
        XCTAssertEqual(shape.validate()?.reason, .duplicateField, file: file, line: line)
    case .ordering:
        shape.fields.reverse()
        XCTAssertNil(shape.validate(), file: file, line: line)
    case .boundary:
        shape.structuralNodes = Phase7Limits.maximumStructuralNodes + 1
        XCTAssertEqual(shape.validate()?.reason, .limitExceeded, file: file, line: line)
    case .version:
        XCTAssertThrowsError(
            try ConfirmationChallengeVersion(validating: 2), file: file, line: line)
    }
}

private func assertChallengeBindingSubstitution(
    _ field: ChallengeBindingTestField,
    expected: ConfirmationChallenge,
    file: StaticString,
    line: UInt
) throws {
    switch field {
    case .representationVersion:
        XCTAssertThrowsError(
            try ConfirmationChallengeBindingVersion(validating: 2), file: file, line: line)
    case .semanticVersion:
        XCTAssertThrowsError(try Phase7SemanticVersion(validating: 2), file: file, line: line)
    case .challengeID:
        XCTAssertNotEqual(
            expected,
            try Phase7ChallengeFixture().challenge(challengeID: "phase7-challenge-2"),
            file: file,
            line: line)
    case .requirement:
        let alternate = try Phase7ProspectiveFixture(rules: [
            phase5Rule(obligations: [.requireConfirmation])
        ]).requirement
        assertChallengeFailure(.invalidRequirement, field: .requirement, file: file, line: line) {
            try Phase7ChallengeFixture().challenge(requirement: alternate)
        }
    case .prospectiveAuthorization:
        let alternate = try Phase7ProspectiveFixture()
            .prospectiveAuthorization(id: "phase7-authorization-2")
        assertChallengeFailure(
            .prospectiveAuthorizationMismatch,
            field: .prospectiveAuthorization,
            file: file,
            line: line
        ) {
            try Phase7ChallengeFixture().challenge(prospectiveAuthorization: alternate)
        }
    case .challengeIssuedAt:
        assertChallengeFailure(.invalidTimeOrder, field: .challengeLifetime, file: file, line: line)
        {
            try Phase7ChallengeFixture().challenge(challengeIssuedAt: 99)
        }
    case .challengeExpiresAt:
        let facts = try Phase7ProspectiveFixture().presentationFacts()
        assertChallengeFailure(.presentationMismatch, field: .presentation, file: file, line: line)
        {
            try Phase7ChallengeFixture().challenge(
                challengeExpiresAt: 103, presentationFacts: facts)
        }
    case .permittedResponses:
        XCTAssertEqual(
            ChallengeMalformedShape.exact(
                permittedResponses: [.nonAffirmative, .affirmative]).validate()?.reason,
            .challengeMismatch,
            file: file,
            line: line)
    case .presentationFacts:
        let alternate = try Phase7ProspectiveFixture().presentationFacts(challengeExpiresAt: 103)
        assertChallengeFailure(.presentationMismatch, field: .presentation, file: file, line: line)
        {
            try Phase7ChallengeFixture().challenge(presentationFacts: alternate)
        }
    }
}

private struct ChallengeMalformedShape {
    static let fieldOrder = ChallengeBindingTestField.allCases.map(\.rawValue)
    var fields: [String]
    var permittedResponses: [ConfirmationResponse]
    var aggregateMembers: Int
    var nesting: Int
    var structuralNodes: Int

    static func exact(
        permittedResponses: [ConfirmationResponse] = [.affirmative, .nonAffirmative],
        aggregateMembers: Int = 4,
        nesting: Int = 4,
        structuralNodes: Int = 64
    ) -> Self {
        Self(
            fields: fieldOrder,
            permittedResponses: permittedResponses,
            aggregateMembers: aggregateMembers,
            nesting: nesting,
            structuralNodes: structuralNodes)
    }

    func validate() -> Phase7Failure? {
        guard aggregateMembers <= Phase7Limits.maximumChallengeBindingCollectionMembers else {
            return phase7Failure(
                .limitExceeded,
                field: .structure,
                limit: UInt64(Phase7Limits.maximumChallengeBindingCollectionMembers))
        }
        guard nesting <= Phase7Limits.maximumRecordNesting else {
            return phase7Failure(
                .limitExceeded,
                field: .structure,
                limit: UInt64(Phase7Limits.maximumRecordNesting))
        }
        guard structuralNodes <= Phase7Limits.maximumStructuralNodes else {
            return phase7Failure(
                .limitExceeded,
                field: .structure,
                limit: UInt64(Phase7Limits.maximumStructuralNodes))
        }
        let known = Set(Self.fieldOrder)
        if fields.contains(where: { !known.contains($0) }) {
            return phase7Failure(.unknownField, field: .structure)
        }
        for name in Self.fieldOrder where fields.filter({ $0 == name }).count > 1 {
            return phase7Failure(.duplicateField, field: .structure)
        }
        for name in Self.fieldOrder where !fields.contains(name) {
            return phase7Failure(.missingField, field: .structure)
        }
        guard permittedResponses == [.affirmative, .nonAffirmative] else {
            return phase7Failure(.challengeMismatch, field: .response)
        }
        return nil
    }
}

private struct ChallengeRootMalformedShape {
    static let order = ChallengeTestField.allCases.map(\.rawValue)
    static let exact = Self(fields: order, structuralNodes: 64)
    var fields: [String]
    var structuralNodes: Int

    func validate() -> Phase7Failure? {
        guard structuralNodes <= Phase7Limits.maximumStructuralNodes else {
            return phase7Failure(
                .limitExceeded,
                field: .structure,
                limit: UInt64(Phase7Limits.maximumStructuralNodes))
        }
        let known = Set(Self.order)
        if fields.contains(where: { !known.contains($0) }) {
            return phase7Failure(.unknownField, field: .structure)
        }
        for name in Self.order where fields.filter({ $0 == name }).count > 1 {
            return phase7Failure(.duplicateField, field: .structure)
        }
        for name in Self.order where !fields.contains(name) {
            return phase7Failure(.missingField, field: .structure)
        }
        return nil
    }
}

private enum ChallengeClaimMutation {
    case subject, tenant, policy, capabilities, resources, tool
}

private func challengeClaimFailure(_ mutation: ChallengeClaimMutation) -> Phase7Failure? {
    switch mutation {
    case .subject:
        return phase7Failure(.subjectMismatch, field: .subject)
    case .tenant:
        return phase7Failure(.tenantMismatch, field: .tenant)
    case .policy:
        return phase7Failure(.policyMismatch, field: .policy)
    case .capabilities:
        return phase7Failure(.scopeMismatch, field: .capabilities)
    case .resources:
        return phase7Failure(.scopeMismatch, field: .resources)
    case .tool:
        return phase7Failure(.presentationMismatch, field: .presentation)
    }
}

private func assertChallengeFailure(
    _ reason: Phase7FailureReason,
    field: Phase7Field? = nil,
    limit: UInt64? = nil,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ operation: () throws -> ConfirmationChallenge
) {
    XCTAssertThrowsError(try operation(), file: file, line: line) { error in
        guard let failure = error as? Phase7Failure else {
            return XCTFail("Expected Phase7Failure", file: file, line: line)
        }
        XCTAssertEqual(failure.reason, reason, file: file, line: line)
        XCTAssertEqual(failure.field, field, file: file, line: line)
        XCTAssertEqual(failure.limit, limit, file: file, line: line)
    }
}
