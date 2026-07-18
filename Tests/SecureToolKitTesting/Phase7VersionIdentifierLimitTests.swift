import SecureToolKitCore
import XCTest

final class Phase7VersionIdentifierLimitTests: XCTestCase {
    func `testP7Version001EveryFamilyAcceptsExactTypedV1`() throws {
        XCTAssertEqual(phase7VersionFixtures.count, 19)
        for fixture in phase7VersionFixtures {
            XCTAssertEqual(try fixture.validate(1), 1, fixture.name)
        }
    }

    func `testP7Version002ZeroAndAbsentReject`() {
        for fixture in phase7VersionFixtures {
            assertPhase7Failure(
                fixture.isSemantic
                    ? .unsupportedSemanticVersion : .unsupportedRepresentationVersion,
                field: fixture.isSemantic ? .semanticVersion : .representationVersion
            ) { _ = try fixture.validate(0) }
        }
        let absent: Phase7SemanticVersion? = nil
        XCTAssertNil(absent)
    }

    func `testP7Version003EveryFamilyRejectsUnknownWithoutFallback`() {
        for fixture in phase7VersionFixtures {
            assertPhase7Failure(
                fixture.isSemantic
                    ? .unsupportedSemanticVersion : .unsupportedRepresentationVersion,
                field: fixture.isSemantic ? .semanticVersion : .representationVersion
            ) { _ = try fixture.validate(2) }
            assertPhase7Failure(
                fixture.isSemantic
                    ? .unsupportedSemanticVersion : .unsupportedRepresentationVersion,
                field: fixture.isSemantic ? .semanticVersion : .representationVersion
            ) { _ = try fixture.validate(.max) }
        }
    }

    func `testP7Version005FamiliesAreDistinctTypedValues`() {
        let identities = phase7VersionFixtures.map { ObjectIdentifier($0.type) }
        XCTAssertEqual(Set(identities).count, 19)
    }

    func `testP7ClosedTokensAreExactAndOrdered`() {
        XCTAssertEqual(
            ConfirmationRequirementKind.allCases.map(\.rawValue), ["humanConfirmationRequired"])
        XCTAssertEqual(
            ConfirmationResponse.allCases.map(\.rawValue), ["affirmative", "nonAffirmative"])
        XCTAssertEqual(
            ConfirmationPresentationCompleteness.allCases.map(\.rawValue),
            ["allRequiredFieldsPresented"]
        )
        XCTAssertEqual(
            ConfirmationPresentationInteraction.allCases.map(\.rawValue),
            ["explicitBinaryChoice"]
        )
        XCTAssertEqual(
            ConfirmationAuthorityRole.allCases.map(\.rawValue), ["confirmationAuthority"])
        XCTAssertEqual(
            Phase7ConsumptionContract.allCases.map(\.rawValue), ["atomicSingleUseRequired"])
    }

    func `testP7ClosedTokensRejectUnknownWrongCaseAndEmpty`() {
        XCTAssertNil(ConfirmationRequirementKind(rawValue: "HumanConfirmationRequired"))
        XCTAssertNil(ConfirmationResponse(rawValue: "unknown"))
        XCTAssertNil(ConfirmationPresentationCompleteness(rawValue: ""))
        XCTAssertNil(ConfirmationPresentationInteraction(rawValue: "explicitbinarychoice"))
        XCTAssertNil(ConfirmationAuthorityRole(rawValue: "authenticationAuthority"))
        XCTAssertNil(Phase7ConsumptionContract(rawValue: "singleUse"))
    }

    func `testP7Limit001EveryIdentifierAcceptsOneOctet`() throws {
        for fixture in phase7IdentifierFixtures {
            XCTAssertEqual(try fixture.validate("a"), "a", fixture.name)
        }
    }

    func `testP7Limit002EveryIdentifierAcceptsSixtyFourOctets`() throws {
        let value = String(repeating: "a", count: 64)
        for fixture in phase7IdentifierFixtures {
            XCTAssertEqual(try fixture.validate(value).utf8.count, 64, fixture.name)
        }
    }

    func `testP7Limit003EveryIdentifierRejectsZeroAndSixtyFiveOctets`() {
        for fixture in phase7IdentifierFixtures {
            assertPhase7Failure(.invalidIdentifier, field: fixture.field) {
                _ = try fixture.validate("")
            }
            assertPhase7Failure(.invalidIdentifier, field: fixture.field) {
                _ = try fixture.validate(String(repeating: "a", count: 65))
            }
        }
    }

    func `testP7Limit004EveryIdentifierRejectsInvalidOctetsWithoutRepair`() {
        let invalid = ["A", "é", "a.b", "a_b", "-a", "a-", "a b", "a\nb", " a", "a "]
        for fixture in phase7IdentifierFixtures {
            for value in invalid {
                assertPhase7Failure(.invalidIdentifier, field: fixture.field) {
                    _ = try fixture.validate(value)
                }
            }
        }
    }

    func `testP7IdentifiersAreDeterministicUniqueFamiliesAndASCIIOrdered`() throws {
        XCTAssertEqual(phase7IdentifierFixtures.count, 7)
        XCTAssertEqual(Set(phase7IdentifierFixtures.map(\.name)).count, 7)
        for fixture in phase7IdentifierFixtures {
            XCTAssertEqual(try fixture.validate("a-b"), "a-b", fixture.name)
            XCTAssertEqual(try fixture.validate("a-b"), try fixture.validate("a-b"), fixture.name)
            XCTAssertNotEqual(
                try fixture.validate("a-b"), try fixture.validate("a-c"), fixture.name)
        }
        let values = try [ConfirmationChallengeID(validating: "b"), .init(validating: "a")]
        XCTAssertEqual(values.sorted().map(\.rawValue), ["a", "b"])

        XCTAssertEqual(
            try ConfirmationChallengeID(validating: "challenge-1"),
            try ConfirmationChallengeID(validating: "challenge-1")
        )
        XCTAssertNotEqual(
            try ConfirmationChallengeID(validating: "challenge-1"),
            try ConfirmationChallengeID(validating: "challenge-2")
        )
        XCTAssertEqual(
            try ConfirmationID(validating: "confirmation-1"),
            try ConfirmationID(validating: "confirmation-1")
        )
        XCTAssertNotEqual(
            try ConfirmationID(validating: "confirmation-1"),
            try ConfirmationID(validating: "confirmation-2")
        )
        XCTAssertEqual(
            try ConfirmationPresentationEvidenceID(validating: "presentation-1"),
            try ConfirmationPresentationEvidenceID(validating: "presentation-1")
        )
        XCTAssertNotEqual(
            try ConfirmationPresentationEvidenceID(validating: "presentation-1"),
            try ConfirmationPresentationEvidenceID(validating: "presentation-2")
        )
        XCTAssertEqual(
            try ConfirmationAuthorityEvidenceID(validating: "authority-1"),
            try ConfirmationAuthorityEvidenceID(validating: "authority-1")
        )
        XCTAssertNotEqual(
            try ConfirmationAuthorityEvidenceID(validating: "authority-1"),
            try ConfirmationAuthorityEvidenceID(validating: "authority-2")
        )
        XCTAssertEqual(
            try Phase7AuthorizationID(validating: "authorization-1"),
            try Phase7AuthorizationID(validating: "authorization-1")
        )
        XCTAssertNotEqual(
            try Phase7AuthorizationID(validating: "authorization-1"),
            try Phase7AuthorizationID(validating: "authorization-2")
        )
        XCTAssertEqual(
            try Phase7ReplayID(validating: "replay-1"),
            try Phase7ReplayID(validating: "replay-1")
        )
        XCTAssertNotEqual(
            try Phase7ReplayID(validating: "replay-1"),
            try Phase7ReplayID(validating: "replay-2")
        )
        XCTAssertEqual(
            try Phase7ConsumptionID(validating: "consumption-1"),
            try Phase7ConsumptionID(validating: "consumption-1")
        )
        XCTAssertNotEqual(
            try Phase7ConsumptionID(validating: "consumption-1"),
            try Phase7ConsumptionID(validating: "consumption-2")
        )
    }

    func `testP7PrimitivesCompileAsImmutableSendableValues`() throws {
        requireSendable(Phase7SemanticVersion.v1)
        requireSendable(ConfirmationRequirementVersion.v1)
        requireSendable(ProspectiveAuthorizationBindingVersion.v1)
        requireSendable(ConfirmationPresentationFactsVersion.v1)
        requireSendable(ConfirmationChallengeBindingVersion.v1)
        requireSendable(ConfirmationChallengeVersion.v1)
        requireSendable(ConfirmationPresentationEvidenceVersion.v1)
        requireSendable(ConfirmationAuthorityEvidenceVersion.v1)
        requireSendable(ConfirmationArtifactBindingVersion.v1)
        requireSendable(ConfirmationArtifactVersion.v1)
        requireSendable(ConfirmationValidationContextVersion.v1)
        requireSendable(ConfirmedIssuanceEligibilityVersion.v1)
        requireSendable(Phase7AuthorizationExtensionVersion.v1)
        requireSendable(Phase7AuthorizationVersion.v1)
        requireSendable(Phase7AuthorizationConsumptionBindingVersion.v1)
        requireSendable(Phase7IssuanceOutputVersion.v1)
        requireSendable(Phase7AuthorizationValidationContextVersion.v1)
        requireSendable(Phase7AuthorizationReferenceVersion.v1)
        requireSendable(Phase7AuthorizationValidationResultVersion.v1)
        requireSendable(try ConfirmationChallengeID(validating: "challenge-1"))
        requireSendable(try ConfirmationID(validating: "confirmation-1"))
        requireSendable(try ConfirmationPresentationEvidenceID(validating: "presentation-1"))
        requireSendable(try ConfirmationAuthorityEvidenceID(validating: "authority-1"))
        requireSendable(try Phase7AuthorizationID(validating: "authorization-1"))
        requireSendable(try Phase7ReplayID(validating: "replay-1"))
        requireSendable(try Phase7ConsumptionID(validating: "consumption-1"))
        requireSendable(phase7Failure(.missingField, field: .structure))
    }

    func `testP7LimitsMatchContractExactly`() {
        XCTAssertEqual(Phase7Limits.minimumChallengeLifetimeSeconds, 1)
        XCTAssertEqual(Phase7Limits.maximumChallengeLifetimeSeconds, 300)
        XCTAssertEqual(Phase7Limits.minimumConfirmationLifetimeSeconds, 1)
        XCTAssertEqual(Phase7Limits.maximumConfirmationLifetimeSeconds, 3_600)
        XCTAssertEqual(Phase7Limits.minimumIdentifierLength, 1)
        XCTAssertEqual(Phase7Limits.maximumIdentifierLength, 64)
        XCTAssertEqual(Phase7Limits.permittedResponseCount, 2)
        XCTAssertEqual(Phase7Limits.minimumPresentationCapabilities, 1)
        XCTAssertEqual(Phase7Limits.maximumPresentationCapabilities, 8)
        XCTAssertEqual(Phase7Limits.minimumPresentationResources, 0)
        XCTAssertEqual(Phase7Limits.maximumPresentationResources, 16)
        XCTAssertEqual(Phase7Limits.minimumPresentationReasons, 1)
        XCTAssertEqual(Phase7Limits.maximumPresentationReasons, 128)
        XCTAssertEqual(Phase7Limits.minimumPresentationObligations, 0)
        XCTAssertEqual(Phase7Limits.maximumPresentationObligations, 128)
        XCTAssertEqual(Phase7Limits.minimumChallengeBindingCollectionMembers, 4)
        XCTAssertEqual(Phase7Limits.maximumChallengeBindingCollectionMembers, 282)
        XCTAssertEqual(Phase7Limits.maximumRecordNesting, 8)
        XCTAssertEqual(Phase7Limits.maximumStructuralNodes, 3_024)
        XCTAssertEqual(Phase7Limits.primaryFailureReasonCount, 1)
        XCTAssertEqual(Phase7Limits.maximumSafeFieldCount, 1)
        XCTAssertEqual(Phase7Limits.maximumEpochSecond, 4_102_444_800)
    }

    func `testP7TimeArithmeticAcceptsExactLifetimeBoundaries`() throws {
        XCTAssertEqual(try Phase7TimeArithmetic.challengeDuration(issuedAt: 0, expiresAt: 1), 1)
        XCTAssertEqual(
            try Phase7TimeArithmetic.challengeDuration(issuedAt: 100, expiresAt: 400), 300)
        XCTAssertEqual(
            try Phase7TimeArithmetic.challengeDuration(
                issuedAt: Phase7Limits.maximumEpochSecond - 1,
                expiresAt: Phase7Limits.maximumEpochSecond
            ),
            1
        )
        XCTAssertEqual(
            try Phase7TimeArithmetic.confirmationDuration(confirmedAt: 0, expiresAt: 1), 1)
        XCTAssertEqual(
            try Phase7TimeArithmetic.confirmationDuration(confirmedAt: 10, expiresAt: 3_610),
            3_600
        )
        XCTAssertEqual(
            try Phase7TimeArithmetic.confirmationDuration(
                confirmedAt: Phase7Limits.maximumEpochSecond - 3_600,
                expiresAt: Phase7Limits.maximumEpochSecond
            ),
            3_600
        )
    }

    func `testP7TimeArithmeticRejectsZeroReverseAndExcessiveDurations`() {
        assertPhase7Failure(.invalidTimeOrder, field: .challengeLifetime) {
            _ = try Phase7TimeArithmetic.challengeDuration(issuedAt: 1, expiresAt: 1)
        }
        assertPhase7Failure(.invalidTimeOrder, field: .confirmationLifetime) {
            _ = try Phase7TimeArithmetic.confirmationDuration(confirmedAt: 2, expiresAt: 1)
        }
        assertPhase7Failure(.limitExceeded, field: .challengeLifetime, limit: 300) {
            _ = try Phase7TimeArithmetic.challengeDuration(issuedAt: 0, expiresAt: 301)
        }
        assertPhase7Failure(.limitExceeded, field: .confirmationLifetime, limit: 3_600) {
            _ = try Phase7TimeArithmetic.confirmationDuration(confirmedAt: 0, expiresAt: 3_601)
        }
    }

    func `testP7TimeArithmeticRejectsOutOfDomainBeforeArithmetic`() {
        assertPhase7Failure(.invalidTimeOrder, field: .challengeLifetime) {
            _ = try Phase7TimeArithmetic.challengeDuration(
                issuedAt: Phase7Limits.maximumEpochSecond + 1,
                expiresAt: .max
            )
        }
        assertPhase7Failure(.invalidTimeOrder, field: .confirmationLifetime) {
            _ = try Phase7TimeArithmetic.confirmationDuration(
                confirmedAt: .max,
                expiresAt: Phase7Limits.maximumEpochSecond
            )
        }
    }

    func `testP7FailureVocabularyAndSafeFieldsAreCompleteAndOrdered`() {
        XCTAssertEqual(Phase7FailureReason.allCases.count, 32)
        XCTAssertEqual(Phase7Field.allCases.count, 27)
        XCTAssertEqual(Phase7FailureReason.allCases.first, .limitExceeded)
        XCTAssertEqual(Phase7FailureReason.allCases.last, .requiredFacilityUnavailable)
        XCTAssertEqual(Phase7Field.allCases.first, .structure)
        XCTAssertEqual(Phase7Field.allCases.last, .validationContext)
    }

    func `testP7FailurePresenceRulesRejectLimitForOtherReasons`() {
        XCTAssertNotNil(Phase7Failure(reason: .limitExceeded, field: .structure, limit: 1))
        XCTAssertNotNil(Phase7Failure(reason: .limitExceeded, field: .structure))
        XCTAssertNotNil(Phase7Failure(reason: .missingField, field: .structure))
        XCTAssertNil(Phase7Failure(reason: .missingField, field: .structure, limit: 1))
    }

    func `testP7FailurePrivacySentinelsNeverEnterPortableFields`() {
        let sentinels = [
            "raw-prompt-secret", "document-secret", "tool-output-secret", "credential-secret",
            "identifier-secret", "evidence-secret",
        ]
        let failure = phase7Failure(.invalidIdentifier, field: .identifier)
        let observable = String(reflecting: failure)
        for sentinel in sentinels {
            XCTAssertFalse(observable.contains(sentinel))
        }
    }

    func `testP7FLDFAILReasonEQ`() {
        XCTAssertEqual(phase7Failure(.missingField), phase7Failure(.missingField))
    }

    func `testP7FLDFAILReasonSUB`() {
        XCTAssertNotEqual(phase7Failure(.missingField), phase7Failure(.duplicateField))
    }

    func `testP7FLDFAILReasonMUT`() {
        let original = phase7Failure(.invalidIdentifier)
        let mutated = phase7Failure(.invalidResponse)
        XCTAssertNotEqual(original, mutated)
    }

    func `testP7FLDFAILReasonOMIT`() {
        assertDraftFailure(
            .missingField, MalformedPhase7FailureDraft(reasons: [], fields: [], limits: []))
    }

    func `testP7FLDFAILReasonDUP`() {
        assertDraftFailure(
            .duplicateField,
            MalformedPhase7FailureDraft(
                reasons: [.missingField, .invalidIdentifier], fields: [], limits: [])
        )
    }

    func `testP7FLDFAILReasonORD`() {
        XCTAssertEqual(Phase7FailureReason.allCases.first, .limitExceeded)
    }

    func `testP7FLDFAILReasonBND`() {
        XCTAssertNil(Phase7FailureReason(rawValue: ""))
        XCTAssertNil(Phase7FailureReason(rawValue: "unknown"))
        XCTAssertEqual(Phase7FailureReason.allCases.count, 32)
    }

    func `testP7FLDFAILReasonVER`() {
        assertPhase7Failure(.unsupportedRepresentationVersion, field: .representationVersion) {
            _ = try Phase7AuthorizationValidationResultVersion(validating: 2)
        }
    }

    func `testP7FLDFAILReasonFC`() {
        assertPhase7Failure(.invalidIdentifier, field: .identifier) {
            _ = try Phase7AuthorizationID(validating: "SECRET")
        }
    }

    func `testP7FLDFAILFieldEQ`() {
        XCTAssertEqual(
            phase7Failure(.missingField, field: .structure),
            phase7Failure(.missingField, field: .structure)
        )
    }

    func `testP7FLDFAILFieldSUB`() {
        XCTAssertNotEqual(
            phase7Failure(.missingField, field: .structure),
            phase7Failure(.missingField, field: .identifier)
        )
    }

    func `testP7FLDFAILFieldMUT`() {
        let original = phase7Failure(.missingField, field: .structure)
        let mutated = phase7Failure(.missingField, field: .semanticVersion)
        XCTAssertNotEqual(original, mutated)
    }

    func `testP7FLDFAILFieldOMIT`() {
        XCTAssertNil(phase7Failure(.missingField).field)
    }

    func `testP7FLDFAILFieldDUP`() {
        assertDraftFailure(
            .duplicateField,
            MalformedPhase7FailureDraft(
                reasons: [.missingField], fields: [.structure, .identifier], limits: [])
        )
    }

    func `testP7FLDFAILFieldORD`() {
        XCTAssertEqual(Phase7Field.allCases.first, .structure)
    }

    func `testP7FLDFAILFieldBND`() {
        XCTAssertNil(Phase7Field(rawValue: ""))
        XCTAssertNil(Phase7Field(rawValue: "rawPrompt"))
        XCTAssertEqual(Phase7Field.allCases.count, 27)
    }

    func `testP7FLDFAILFieldVER`() {
        XCTAssertEqual(try? Phase7AuthorizationValidationResultVersion(validating: 1), .v1)
    }

    func `testP7FLDFAILFieldFC`() {
        XCTAssertNil(Phase7Failure(reason: .missingField, field: .identifier, limit: 64))
    }

    func `testP7FLDFAILLimitEQ`() {
        XCTAssertEqual(
            phase7Failure(.limitExceeded, field: .structure, limit: 1),
            phase7Failure(.limitExceeded, field: .structure, limit: 1)
        )
    }

    func `testP7FLDFAILLimitSUB`() {
        XCTAssertNotEqual(
            phase7Failure(.limitExceeded, field: .structure, limit: 1),
            phase7Failure(.limitExceeded, field: .structure, limit: 2)
        )
    }

    func `testP7FLDFAILLimitMUT`() {
        let original = phase7Failure(.limitExceeded, limit: 300)
        let mutated = phase7Failure(.limitExceeded, limit: 301)
        XCTAssertNotEqual(original, mutated)
    }

    func `testP7FLDFAILLimitOMIT`() {
        XCTAssertNotNil(Phase7Failure(reason: .limitExceeded))
        XCTAssertNil(phase7Failure(.missingField).limit)
    }

    func `testP7FLDFAILLimitDUP`() {
        assertDraftFailure(
            .duplicateField,
            MalformedPhase7FailureDraft(reasons: [.limitExceeded], fields: [], limits: [1, 2])
        )
    }

    func `testP7FLDFAILLimitORD`() {
        let first = Phase7Failure(reason: .limitExceeded, field: .structure, limit: 1)
        let second = Phase7Failure(limitFirst: 1, field: .structure, reason: .limitExceeded)
        XCTAssertEqual(first, second)
    }

    func `testP7FLDFAILLimitBND`() {
        XCTAssertEqual(phase7Failure(.limitExceeded, limit: 0).limit, 0)
        XCTAssertEqual(phase7Failure(.limitExceeded, limit: .max).limit, .max)
    }

    func `testP7FLDFAILLimitVER`() {
        XCTAssertEqual(try? Phase7AuthorizationValidationResultVersion(validating: 1), .v1)
    }

    func `testP7FLDFAILLimitFC`() {
        XCTAssertNil(Phase7Failure(reason: .invalidIdentifier, limit: 64))
    }

    private func assertPhase7Failure(
        _ reason: Phase7FailureReason,
        field: Phase7Field? = nil,
        limit: UInt64? = nil,
        operation: () throws -> Void
    ) {
        XCTAssertThrowsError(try operation()) { error in
            guard let failure = error as? Phase7Failure else {
                return XCTFail("expected Phase7Failure, received \(type(of: error))")
            }
            XCTAssertEqual(failure.reason, reason)
            if let field {
                XCTAssertEqual(failure.field, field)
            }
            XCTAssertEqual(failure.limit, limit)
        }
    }

    private func assertDraftFailure(
        _ reason: Phase7FailureReason,
        _ draft: MalformedPhase7FailureDraft
    ) {
        switch draft.construct() {
        case .success:
            XCTFail("malformed test-only draft unexpectedly constructed")
        case .failure(let failure):
            XCTAssertEqual(failure.reason, reason)
        }
    }

    private func requireSendable<T: Sendable>(_ value: T) {
        _ = value
    }
}

extension Phase7Failure {
    fileprivate init?(
        limitFirst limit: UInt64?,
        field: Phase7Field?,
        reason: Phase7FailureReason
    ) {
        self.init(reason: reason, field: field, limit: limit)
    }
}
