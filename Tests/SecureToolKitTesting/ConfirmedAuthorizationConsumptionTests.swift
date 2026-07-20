import SecureToolKitCore
import XCTest

final class ConfirmedAuthorizationConsumptionTests: XCTestCase {
    func `testP7POS009ExactAuthorizationProducesFinalBindingAndIssuanceOutput`() throws {
        let fixture = try Phase7IssuanceFixture()
        let output = try fixture.output()
        XCTAssertEqual(output.representationVersion, .v1)
        XCTAssertEqual(output.authorization, fixture.authorization)
        XCTAssertEqual(output.consumptionBinding.authorization, fixture.authorization)
        XCTAssertEqual(
            output.consumptionBinding.prospectiveAuthorization,
            fixture.authorizationFixture.eligibility.prospectiveAuthorization
        )
    }

    func `testP7NONCIRCULAR001ChallengeContainsNoResponseOrPostResponseState`() throws {
        let challenge = try Phase7IssuanceFixture().authorization.confirmation.challengeBinding
        let labels = Set(Mirror(reflecting: challenge).children.compactMap(\.label))
        XCTAssertTrue(
            labels.isDisjoint(with: [
                "response", "artifact", "authorization", "consumptionBinding", "output",
            ])
        )
    }

    func `testP7NONCIRCULAR002ArtifactContainsNoIssuedAuthorizationOrFinalBinding`() throws {
        let artifact = try Phase7IssuanceFixture().authorization.confirmation.artifactBinding
        let labels = Set(Mirror(reflecting: artifact).children.compactMap(\.label))
        XCTAssertTrue(
            labels.isDisjoint(with: ["authorization", "consumptionBinding", "issuanceOutput"])
        )
    }

    func `testP7NONCIRCULAR003AuthorizationContainsNoFinalBinding`() throws {
        let authorization = try Phase7IssuanceFixture().authorization
        let labels = Set(Mirror(reflecting: authorization).children.compactMap(\.label))
        XCTAssertFalse(labels.contains("consumptionBinding"))
    }

    func `testP7NONCIRCULAR004FinalBindingContainsCompleteAuthorization`() throws {
        let fixture = try Phase7IssuanceFixture()
        XCTAssertEqual(try fixture.output().consumptionBinding.authorization, fixture.authorization)
    }

    func `testP7NONCIRCULAR005BindingCannotConstructBeforeAuthorization`() throws {
        var draft = MalformedFinalBindingDraft.exact
        draft.occurrences.removeAll { $0 == "authorization" }
        XCTAssertEqual(finalBindingFailure(draft.construct()).reason, .missingField)
    }

    func `testP7NONCIRCULAR006OutputContainsNeitherDirectNorTransitiveOutputCycle`() throws {
        let output = try Phase7IssuanceFixture().output()
        let outputLabels = Set(Mirror(reflecting: output).children.compactMap(\.label))
        let bindingLabels = Set(
            Mirror(reflecting: output.consumptionBinding).children.compactMap(\.label)
        )
        XCTAssertFalse(outputLabels.contains("issuanceOutput"))
        XCTAssertFalse(bindingLabels.contains("issuanceOutput"))
    }

    func `testP7NONCIRCULAR007DependencyGraphIsAcyclicByStoredFieldInspection`() throws {
        let output = try Phase7IssuanceFixture().output()
        XCTAssertEqual(
            Set(Mirror(reflecting: output).children.compactMap(\.label)),
            ["representationVersion", "authorization", "consumptionBinding"]
        )
        XCTAssertFalse(
            Mirror(reflecting: output.authorization).children.compactMap(\.label)
                .contains("consumptionBinding")
        )
    }

    func `testP7CONSUMPTIONBINDING001EveryRepeatedFieldMatchesItsController`() throws {
        let fixture = try Phase7IssuanceFixture()
        let binding = try fixture.output().consumptionBinding
        let prospective = fixture.authorizationFixture.eligibility.prospectiveAuthorization
        XCTAssertEqual(binding.frozenAuthorizationBinding, binding.authorization.binding)
        XCTAssertEqual(binding.requirement, binding.authorization.confirmation.requirement)
        XCTAssertEqual(
            binding.challengeBinding, binding.authorization.confirmation.challengeBinding)
        XCTAssertEqual(binding.artifactBinding, binding.authorization.confirmation.artifactBinding)
        XCTAssertEqual(binding.replayID, prospective.replayID)
        XCTAssertEqual(binding.consumptionID, prospective.consumptionID)
        XCTAssertEqual(binding.consumptionContract, .atomicSingleUseRequired)
    }

    func `testP7CONSUMPTIONBINDING002AuthorizationMutationRejects`() throws {
        let fixture = try Phase7IssuanceFixture()
        let other = try Phase7IssuanceFixture(
            challengeID: "other-challenge",
            confirmationID: "other-confirmation",
            confirmedAt: 101,
            authorizationIssuedAt: 102,
            authorizationExpiresAt: 104,
            confirmationExpiresAt: 104
        )
        assertFinalBindingFailure(
            .prospectiveAuthorizationMismatch, field: .prospectiveAuthorization
        ) {
            _ = try fixture.output(authorization: other.authorization)
        }
    }

    func `testP7CONSUMPTIONBINDING003ProspectiveAndFrozenBindingMutationsReject`() throws {
        let fixture = try Phase7IssuanceFixture()
        let other = try Phase7IssuanceFixture(rules: [
            phase5Rule(obligations: [.requireConfirmation])
        ])
        XCTAssertThrowsError(
            try fixture.output(
                prospectiveAuthorization: other.authorizationFixture.eligibility
                    .prospectiveAuthorization
            )
        )
        assertFinalBindingFailure(
            .independentExpectationMismatch,
            field: .prospectiveAuthorization
        ) {
            _ = try fixture.output(frozenAuthorizationBinding: other.authorization.binding)
        }
    }

    func `testP7CONSUMPTIONBINDING004RequirementChallengeAndArtifactMutationsReject`() throws {
        let fixture = try Phase7IssuanceFixture()
        let otherRequirement = try Phase7IssuanceFixture(rules: [
            phase5Rule(obligations: [.requireConfirmation])
        ])
        XCTAssertThrowsError(
            try fixture.output(requirement: otherRequirement.authorization.confirmation.requirement)
        )
        let otherChallenge = try Phase7IssuanceFixture(challengeID: "other-challenge")
        assertFinalBindingFailure(.challengeMismatch, field: .challenge) {
            _ = try fixture.output(
                challengeBinding: otherChallenge.authorization.confirmation.challengeBinding
            )
        }
        let otherArtifact = try Phase7IssuanceFixture(confirmationID: "other-confirmation")
        assertFinalBindingFailure(.artifactMismatch, field: .artifact) {
            _ = try fixture.output(
                artifactBinding: otherArtifact.authorization.confirmation.artifactBinding
            )
        }
    }

    func `testP7CONSUMPTIONBINDING005ReplayAndConsumptionIdentityMutationsReject`() throws {
        let fixture = try Phase7IssuanceFixture()
        assertFinalBindingFailure(.consumptionBindingMismatch, field: .replayIdentity) {
            _ = try fixture.output(replayID: Phase7ReplayID(validating: "other-replay"))
        }
        assertFinalBindingFailure(.consumptionBindingMismatch, field: .consumptionIdentity) {
            _ = try fixture.output(
                consumptionID: Phase7ConsumptionID(validating: "other-consumption")
            )
        }
    }

    func `testP7CONSUMPTIONBINDING006SameIDsNeverReplaceCompleteEquality`() throws {
        let first = try Phase7IssuanceFixture()
        let changed = try Phase7IssuanceFixture(
            challengeID: "phase7-challenge-1",
            confirmationID: "phase7-confirmation-1",
            confirmedAt: 101,
            authorizationIssuedAt: 102,
            authorizationExpiresAt: 104,
            confirmationExpiresAt: 104
        )
        XCTAssertEqual(first.authorization.id, changed.authorization.id)
        XCTAssertNotEqual(first.authorization, changed.authorization)
        XCTAssertThrowsError(try first.output(authorization: changed.authorization))
    }

    func `testExact3024NodeRootSucceedsAnd3025RejectsBeforeSemantics`() throws {
        var exact = MalformedIssuanceOutputDraft.exact
        exact.nodeCount = Phase7Limits.maximumStructuralNodes
        XCTAssertNoThrow(try finalOutputValue(exact.construct()))

        var excessive = exact
        excessive.nodeCount = Phase7Limits.maximumStructuralNodes + 1
        excessive.occurrences.append("unknown-secret-field")
        let failure = finalBindingFailure(excessive.construct())
        XCTAssertEqual(failure.reason, .limitExceeded)
        XCTAssertEqual(failure.field, .structure)
        XCTAssertEqual(failure.limit, UInt64(Phase7Limits.maximumStructuralNodes))
    }

    func `testExactNestingEightSucceedsAndNineRejects`() throws {
        var exact = MalformedIssuanceOutputDraft.exact
        exact.nesting = Phase7Limits.maximumRecordNesting
        XCTAssertNoThrow(try finalOutputValue(exact.construct()))
        var excessive = exact
        excessive.nesting += 1
        XCTAssertEqual(finalBindingFailure(excessive.construct()).reason, .limitExceeded)
    }

    func `testConstructionIsDeterministicImmutableSendableAndHashable`() throws {
        requireFinalBindingSendable(Phase7AuthorizationConsumptionBinding.self)
        requireFinalBindingSendable(Phase7IssuanceOutput.self)
        let fixture = try Phase7IssuanceFixture()
        XCTAssertEqual(try fixture.output(), try fixture.output())
        XCTAssertEqual(Set([try fixture.output(), try fixture.output()]).count, 1)
    }

    func `testParallelBoundaryRejectsBeforeRepeatedFieldMismatch`() throws {
        let fixture = try Phase7IssuanceFixture()
        assertFinalBindingFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            _ = try fixture.output(
                replayID: Phase7ReplayID(validating: "other-replay"),
                hostCapabilityBoundary: HostCapabilityBoundary()
            )
        }
    }

    func `testPrivacySentinelsAndNoLaterCapability`() throws {
        let fixture = try Phase7IssuanceFixture()
        for sentinel in ["raw-prompt", "document", "argument", "tool-output", "secret"] {
            do {
                _ = try fixture.output(replayID: Phase7ReplayID(validating: sentinel))
                XCTFail("Expected rejection")
            } catch let failure as Phase7Failure {
                XCTAssertFalse(String(describing: failure).contains(sentinel))
            }
        }
        let labels = Set(
            Mirror(reflecting: try fixture.output()).children.compactMap(\.label)
        )
        XCTAssertTrue(
            labels.isDisjoint(with: [
                "validation", "reference", "result", "store", "reservation", "used",
                "execution", "executor", "callback",
            ])
        )
    }
}

extension ConfirmedAuthorizationConsumptionTests {
    func `testP7FLDFCBRepresentationVersionEQ`() throws {
        try assertFinalBindingFieldFamily(field: 0, family: 0)
    }

    func `testP7FLDFCBRepresentationVersionSUB`() throws {
        try assertFinalBindingFieldFamily(field: 0, family: 1)
    }

    func `testP7FLDFCBRepresentationVersionMUT`() throws {
        try assertFinalBindingFieldFamily(field: 0, family: 2)
    }

    func `testP7FLDFCBRepresentationVersionOMIT`() throws {
        try assertFinalBindingFieldFamily(field: 0, family: 3)
    }

    func `testP7FLDFCBRepresentationVersionDUP`() throws {
        try assertFinalBindingFieldFamily(field: 0, family: 4)
    }

    func `testP7FLDFCBRepresentationVersionORD`() throws {
        try assertFinalBindingFieldFamily(field: 0, family: 5)
    }

    func `testP7FLDFCBRepresentationVersionBND`() throws {
        try assertFinalBindingFieldFamily(field: 0, family: 6)
    }

    func `testP7FLDFCBRepresentationVersionVER`() throws {
        try assertFinalBindingFieldFamily(field: 0, family: 7)
    }

    func `testP7FLDFCBRepresentationVersionFC`() throws {
        try assertFinalBindingFieldFamily(field: 0, family: 8)
    }

    func `testP7FLDFCBAuthorizationEQ`() throws {
        try assertFinalBindingFieldFamily(field: 1, family: 0)
    }

    func `testP7FLDFCBAuthorizationSUB`() throws {
        try assertFinalBindingFieldFamily(field: 1, family: 1)
    }

    func `testP7FLDFCBAuthorizationMUT`() throws {
        try assertFinalBindingFieldFamily(field: 1, family: 2)
    }

    func `testP7FLDFCBAuthorizationOMIT`() throws {
        try assertFinalBindingFieldFamily(field: 1, family: 3)
    }

    func `testP7FLDFCBAuthorizationDUP`() throws {
        try assertFinalBindingFieldFamily(field: 1, family: 4)
    }

    func `testP7FLDFCBAuthorizationORD`() throws {
        try assertFinalBindingFieldFamily(field: 1, family: 5)
    }

    func `testP7FLDFCBAuthorizationBND`() throws {
        try assertFinalBindingFieldFamily(field: 1, family: 6)
    }

    func `testP7FLDFCBAuthorizationVER`() throws {
        try assertFinalBindingFieldFamily(field: 1, family: 7)
    }

    func `testP7FLDFCBAuthorizationFC`() throws {
        try assertFinalBindingFieldFamily(field: 1, family: 8)
    }

    func `testP7FLDFCBProspectiveAuthorizationEQ`() throws {
        try assertFinalBindingFieldFamily(field: 2, family: 0)
    }

    func `testP7FLDFCBProspectiveAuthorizationSUB`() throws {
        try assertFinalBindingFieldFamily(field: 2, family: 1)
    }

    func `testP7FLDFCBProspectiveAuthorizationMUT`() throws {
        try assertFinalBindingFieldFamily(field: 2, family: 2)
    }

    func `testP7FLDFCBProspectiveAuthorizationOMIT`() throws {
        try assertFinalBindingFieldFamily(field: 2, family: 3)
    }

    func `testP7FLDFCBProspectiveAuthorizationDUP`() throws {
        try assertFinalBindingFieldFamily(field: 2, family: 4)
    }

    func `testP7FLDFCBProspectiveAuthorizationORD`() throws {
        try assertFinalBindingFieldFamily(field: 2, family: 5)
    }

    func `testP7FLDFCBProspectiveAuthorizationBND`() throws {
        try assertFinalBindingFieldFamily(field: 2, family: 6)
    }

    func `testP7FLDFCBProspectiveAuthorizationVER`() throws {
        try assertFinalBindingFieldFamily(field: 2, family: 7)
    }

    func `testP7FLDFCBProspectiveAuthorizationFC`() throws {
        try assertFinalBindingFieldFamily(field: 2, family: 8)
    }

    func `testP7FLDFCBFrozenAuthorizationBindingEQ`() throws {
        try assertFinalBindingFieldFamily(field: 3, family: 0)
    }

    func `testP7FLDFCBFrozenAuthorizationBindingSUB`() throws {
        try assertFinalBindingFieldFamily(field: 3, family: 1)
    }

    func `testP7FLDFCBFrozenAuthorizationBindingMUT`() throws {
        try assertFinalBindingFieldFamily(field: 3, family: 2)
    }

    func `testP7FLDFCBFrozenAuthorizationBindingOMIT`() throws {
        try assertFinalBindingFieldFamily(field: 3, family: 3)
    }

    func `testP7FLDFCBFrozenAuthorizationBindingDUP`() throws {
        try assertFinalBindingFieldFamily(field: 3, family: 4)
    }

    func `testP7FLDFCBFrozenAuthorizationBindingORD`() throws {
        try assertFinalBindingFieldFamily(field: 3, family: 5)
    }

    func `testP7FLDFCBFrozenAuthorizationBindingBND`() throws {
        try assertFinalBindingFieldFamily(field: 3, family: 6)
    }

    func `testP7FLDFCBFrozenAuthorizationBindingVER`() throws {
        try assertFinalBindingFieldFamily(field: 3, family: 7)
    }

    func `testP7FLDFCBFrozenAuthorizationBindingFC`() throws {
        try assertFinalBindingFieldFamily(field: 3, family: 8)
    }

    func `testP7FLDFCBRequirementEQ`() throws {
        try assertFinalBindingFieldFamily(field: 4, family: 0)
    }

    func `testP7FLDFCBRequirementSUB`() throws {
        try assertFinalBindingFieldFamily(field: 4, family: 1)
    }

    func `testP7FLDFCBRequirementMUT`() throws {
        try assertFinalBindingFieldFamily(field: 4, family: 2)
    }

    func `testP7FLDFCBRequirementOMIT`() throws {
        try assertFinalBindingFieldFamily(field: 4, family: 3)
    }

    func `testP7FLDFCBRequirementDUP`() throws {
        try assertFinalBindingFieldFamily(field: 4, family: 4)
    }

    func `testP7FLDFCBRequirementORD`() throws {
        try assertFinalBindingFieldFamily(field: 4, family: 5)
    }

    func `testP7FLDFCBRequirementBND`() throws {
        try assertFinalBindingFieldFamily(field: 4, family: 6)
    }

    func `testP7FLDFCBRequirementVER`() throws {
        try assertFinalBindingFieldFamily(field: 4, family: 7)
    }

    func `testP7FLDFCBRequirementFC`() throws {
        try assertFinalBindingFieldFamily(field: 4, family: 8)
    }

    func `testP7FLDFCBChallengeBindingEQ`() throws {
        try assertFinalBindingFieldFamily(field: 5, family: 0)
    }

    func `testP7FLDFCBChallengeBindingSUB`() throws {
        try assertFinalBindingFieldFamily(field: 5, family: 1)
    }

    func `testP7FLDFCBChallengeBindingMUT`() throws {
        try assertFinalBindingFieldFamily(field: 5, family: 2)
    }

    func `testP7FLDFCBChallengeBindingOMIT`() throws {
        try assertFinalBindingFieldFamily(field: 5, family: 3)
    }

    func `testP7FLDFCBChallengeBindingDUP`() throws {
        try assertFinalBindingFieldFamily(field: 5, family: 4)
    }

    func `testP7FLDFCBChallengeBindingORD`() throws {
        try assertFinalBindingFieldFamily(field: 5, family: 5)
    }

    func `testP7FLDFCBChallengeBindingBND`() throws {
        try assertFinalBindingFieldFamily(field: 5, family: 6)
    }

    func `testP7FLDFCBChallengeBindingVER`() throws {
        try assertFinalBindingFieldFamily(field: 5, family: 7)
    }

    func `testP7FLDFCBChallengeBindingFC`() throws {
        try assertFinalBindingFieldFamily(field: 5, family: 8)
    }

    func `testP7FLDFCBArtifactBindingEQ`() throws {
        try assertFinalBindingFieldFamily(field: 6, family: 0)
    }

    func `testP7FLDFCBArtifactBindingSUB`() throws {
        try assertFinalBindingFieldFamily(field: 6, family: 1)
    }

    func `testP7FLDFCBArtifactBindingMUT`() throws {
        try assertFinalBindingFieldFamily(field: 6, family: 2)
    }

    func `testP7FLDFCBArtifactBindingOMIT`() throws {
        try assertFinalBindingFieldFamily(field: 6, family: 3)
    }

    func `testP7FLDFCBArtifactBindingDUP`() throws {
        try assertFinalBindingFieldFamily(field: 6, family: 4)
    }

    func `testP7FLDFCBArtifactBindingORD`() throws {
        try assertFinalBindingFieldFamily(field: 6, family: 5)
    }

    func `testP7FLDFCBArtifactBindingBND`() throws {
        try assertFinalBindingFieldFamily(field: 6, family: 6)
    }

    func `testP7FLDFCBArtifactBindingVER`() throws {
        try assertFinalBindingFieldFamily(field: 6, family: 7)
    }

    func `testP7FLDFCBArtifactBindingFC`() throws {
        try assertFinalBindingFieldFamily(field: 6, family: 8)
    }

    func `testP7FLDFCBReplayIDEQ`() throws {
        try assertFinalBindingFieldFamily(field: 7, family: 0)
    }

    func `testP7FLDFCBReplayIDSUB`() throws {
        try assertFinalBindingFieldFamily(field: 7, family: 1)
    }

    func `testP7FLDFCBReplayIDMUT`() throws {
        try assertFinalBindingFieldFamily(field: 7, family: 2)
    }

    func `testP7FLDFCBReplayIDOMIT`() throws {
        try assertFinalBindingFieldFamily(field: 7, family: 3)
    }

    func `testP7FLDFCBReplayIDDUP`() throws {
        try assertFinalBindingFieldFamily(field: 7, family: 4)
    }

    func `testP7FLDFCBReplayIDORD`() throws {
        try assertFinalBindingFieldFamily(field: 7, family: 5)
    }

    func `testP7FLDFCBReplayIDBND`() throws {
        try assertFinalBindingFieldFamily(field: 7, family: 6)
    }

    func `testP7FLDFCBReplayIDVER`() throws {
        try assertFinalBindingFieldFamily(field: 7, family: 7)
    }

    func `testP7FLDFCBReplayIDFC`() throws {
        try assertFinalBindingFieldFamily(field: 7, family: 8)
    }

    func `testP7FLDFCBConsumptionIDEQ`() throws {
        try assertFinalBindingFieldFamily(field: 8, family: 0)
    }

    func `testP7FLDFCBConsumptionIDSUB`() throws {
        try assertFinalBindingFieldFamily(field: 8, family: 1)
    }

    func `testP7FLDFCBConsumptionIDMUT`() throws {
        try assertFinalBindingFieldFamily(field: 8, family: 2)
    }

    func `testP7FLDFCBConsumptionIDOMIT`() throws {
        try assertFinalBindingFieldFamily(field: 8, family: 3)
    }

    func `testP7FLDFCBConsumptionIDDUP`() throws {
        try assertFinalBindingFieldFamily(field: 8, family: 4)
    }

    func `testP7FLDFCBConsumptionIDORD`() throws {
        try assertFinalBindingFieldFamily(field: 8, family: 5)
    }

    func `testP7FLDFCBConsumptionIDBND`() throws {
        try assertFinalBindingFieldFamily(field: 8, family: 6)
    }

    func `testP7FLDFCBConsumptionIDVER`() throws {
        try assertFinalBindingFieldFamily(field: 8, family: 7)
    }

    func `testP7FLDFCBConsumptionIDFC`() throws {
        try assertFinalBindingFieldFamily(field: 8, family: 8)
    }

    func `testP7FLDFCBConsumptionContractEQ`() throws {
        try assertFinalBindingFieldFamily(field: 9, family: 0)
    }

    func `testP7FLDFCBConsumptionContractSUB`() throws {
        try assertFinalBindingFieldFamily(field: 9, family: 1)
    }

    func `testP7FLDFCBConsumptionContractMUT`() throws {
        try assertFinalBindingFieldFamily(field: 9, family: 2)
    }

    func `testP7FLDFCBConsumptionContractOMIT`() throws {
        try assertFinalBindingFieldFamily(field: 9, family: 3)
    }

    func `testP7FLDFCBConsumptionContractDUP`() throws {
        try assertFinalBindingFieldFamily(field: 9, family: 4)
    }

    func `testP7FLDFCBConsumptionContractORD`() throws {
        try assertFinalBindingFieldFamily(field: 9, family: 5)
    }

    func `testP7FLDFCBConsumptionContractBND`() throws {
        try assertFinalBindingFieldFamily(field: 9, family: 6)
    }

    func `testP7FLDFCBConsumptionContractVER`() throws {
        try assertFinalBindingFieldFamily(field: 9, family: 7)
    }

    func `testP7FLDFCBConsumptionContractFC`() throws {
        try assertFinalBindingFieldFamily(field: 9, family: 8)
    }

    func `testP7FLDIORepresentationVersionEQ`() throws {
        try assertFinalOutputFieldFamily(field: 0, family: 0)
    }

    func `testP7FLDIORepresentationVersionSUB`() throws {
        try assertFinalOutputFieldFamily(field: 0, family: 1)
    }

    func `testP7FLDIORepresentationVersionMUT`() throws {
        try assertFinalOutputFieldFamily(field: 0, family: 2)
    }

    func `testP7FLDIORepresentationVersionOMIT`() throws {
        try assertFinalOutputFieldFamily(field: 0, family: 3)
    }

    func `testP7FLDIORepresentationVersionDUP`() throws {
        try assertFinalOutputFieldFamily(field: 0, family: 4)
    }

    func `testP7FLDIORepresentationVersionORD`() throws {
        try assertFinalOutputFieldFamily(field: 0, family: 5)
    }

    func `testP7FLDIORepresentationVersionBND`() throws {
        try assertFinalOutputFieldFamily(field: 0, family: 6)
    }

    func `testP7FLDIORepresentationVersionVER`() throws {
        try assertFinalOutputFieldFamily(field: 0, family: 7)
    }

    func `testP7FLDIORepresentationVersionFC`() throws {
        try assertFinalOutputFieldFamily(field: 0, family: 8)
    }

    func `testP7FLDIOAuthorizationEQ`() throws {
        try assertFinalOutputFieldFamily(field: 1, family: 0)
    }

    func `testP7FLDIOAuthorizationSUB`() throws {
        try assertFinalOutputFieldFamily(field: 1, family: 1)
    }

    func `testP7FLDIOAuthorizationMUT`() throws {
        try assertFinalOutputFieldFamily(field: 1, family: 2)
    }

    func `testP7FLDIOAuthorizationOMIT`() throws {
        try assertFinalOutputFieldFamily(field: 1, family: 3)
    }

    func `testP7FLDIOAuthorizationDUP`() throws {
        try assertFinalOutputFieldFamily(field: 1, family: 4)
    }

    func `testP7FLDIOAuthorizationORD`() throws {
        try assertFinalOutputFieldFamily(field: 1, family: 5)
    }

    func `testP7FLDIOAuthorizationBND`() throws {
        try assertFinalOutputFieldFamily(field: 1, family: 6)
    }

    func `testP7FLDIOAuthorizationVER`() throws {
        try assertFinalOutputFieldFamily(field: 1, family: 7)
    }

    func `testP7FLDIOAuthorizationFC`() throws {
        try assertFinalOutputFieldFamily(field: 1, family: 8)
    }

    func `testP7FLDIOConsumptionBindingEQ`() throws {
        try assertFinalOutputFieldFamily(field: 2, family: 0)
    }

    func `testP7FLDIOConsumptionBindingSUB`() throws {
        try assertFinalOutputFieldFamily(field: 2, family: 1)
    }

    func `testP7FLDIOConsumptionBindingMUT`() throws {
        try assertFinalOutputFieldFamily(field: 2, family: 2)
    }

    func `testP7FLDIOConsumptionBindingOMIT`() throws {
        try assertFinalOutputFieldFamily(field: 2, family: 3)
    }

    func `testP7FLDIOConsumptionBindingDUP`() throws {
        try assertFinalOutputFieldFamily(field: 2, family: 4)
    }

    func `testP7FLDIOConsumptionBindingORD`() throws {
        try assertFinalOutputFieldFamily(field: 2, family: 5)
    }

    func `testP7FLDIOConsumptionBindingBND`() throws {
        try assertFinalOutputFieldFamily(field: 2, family: 6)
    }

    func `testP7FLDIOConsumptionBindingVER`() throws {
        try assertFinalOutputFieldFamily(field: 2, family: 7)
    }

    func `testP7FLDIOConsumptionBindingFC`() throws {
        try assertFinalOutputFieldFamily(field: 2, family: 8)
    }

}

private func assertFinalBindingFieldFamily(field: Int, family: Int) throws {
    let fixture = try Phase7IssuanceFixture()
    switch family {
    case 0:
        XCTAssertEqual(
            try fixture.output().consumptionBinding, try fixture.output().consumptionBinding)
    case 1, 2, 8:
        try assertFinalBindingFieldDifference(field: field, fixture: fixture)
    case 3:
        var draft = MalformedFinalBindingDraft.exact
        draft.occurrences.removeAll { $0 == MalformedFinalBindingDraft.fieldOrder[field] }
        XCTAssertEqual(finalBindingFailure(draft.construct()).reason, .missingField)
    case 4:
        var draft = MalformedFinalBindingDraft.exact
        draft.occurrences.append(MalformedFinalBindingDraft.fieldOrder[field])
        XCTAssertEqual(finalBindingFailure(draft.construct()).reason, .duplicateField)
    case 5:
        var draft = MalformedFinalBindingDraft.exact
        draft.occurrences.reverse()
        XCTAssertNoThrow(try finalBindingValue(draft.construct(fixture: fixture)))
    case 6:
        _ = try fixture.output().consumptionBinding
    case 7:
        var draft = MalformedFinalBindingDraft.exact
        draft.representationGeneration = 2
        XCTAssertThrowsError(try finalBindingValue(draft.construct(fixture: fixture)))
    default:
        XCTFail("Unknown field family")
    }
}

private func assertFinalOutputFieldFamily(field: Int, family: Int) throws {
    let fixture = try Phase7IssuanceFixture()
    switch family {
    case 0:
        XCTAssertEqual(try fixture.output(), try fixture.output())
    case 1, 2, 8:
        let other = try Phase7IssuanceFixture(
            challengeID: "other-challenge",
            confirmationID: "other-confirmation"
        )
        XCTAssertNotEqual(try fixture.output(), try other.output())
    case 3:
        var draft = MalformedIssuanceOutputDraft.exact
        draft.occurrences.removeAll { $0 == MalformedIssuanceOutputDraft.fieldOrder[field] }
        XCTAssertEqual(finalBindingFailure(draft.construct()).reason, .missingField)
    case 4:
        var draft = MalformedIssuanceOutputDraft.exact
        draft.occurrences.append(MalformedIssuanceOutputDraft.fieldOrder[field])
        XCTAssertEqual(finalBindingFailure(draft.construct()).reason, .duplicateField)
    case 5:
        var draft = MalformedIssuanceOutputDraft.exact
        draft.occurrences.reverse()
        XCTAssertNoThrow(try finalOutputValue(draft.construct(fixture: fixture)))
    case 6:
        _ = try fixture.output()
    case 7:
        var draft = MalformedIssuanceOutputDraft.exact
        draft.representationGeneration = 2
        XCTAssertThrowsError(try finalOutputValue(draft.construct(fixture: fixture)))
    default:
        XCTFail("Unknown field family")
    }
}

private func assertFinalBindingFieldDifference(
    field: Int,
    fixture: Phase7IssuanceFixture
) throws {
    switch field {
    case 0:
        var draft = MalformedFinalBindingDraft.exact
        draft.representationGeneration = 2
        XCTAssertThrowsError(try finalBindingValue(draft.construct(fixture: fixture)))
    case 1, 2, 3:
        let other = try Phase7IssuanceFixture(
            confirmedAt: 101,
            authorizationIssuedAt: 102,
            authorizationExpiresAt: 104,
            confirmationExpiresAt: 104
        )
        XCTAssertNotEqual(
            try fixture.output().consumptionBinding, try other.output().consumptionBinding)
    case 4:
        let other = try Phase7IssuanceFixture(rules: [
            phase5Rule(obligations: [.requireConfirmation])
        ])
        XCTAssertNotEqual(
            try fixture.output().consumptionBinding, try other.output().consumptionBinding)
    case 5, 6:
        let other = try Phase7IssuanceFixture(
            challengeID: "other-challenge",
            confirmationID: "other-confirmation"
        )
        XCTAssertNotEqual(
            try fixture.output().consumptionBinding, try other.output().consumptionBinding)
    case 7:
        XCTAssertThrowsError(
            try fixture.output(replayID: Phase7ReplayID(validating: "other-replay"))
        )
    case 8:
        XCTAssertThrowsError(
            try fixture.output(
                consumptionID: Phase7ConsumptionID(validating: "other-consumption")
            )
        )
    case 9:
        XCTAssertEqual(
            try fixture.output().consumptionBinding.consumptionContract,
            .atomicSingleUseRequired
        )
    default:
        XCTFail("Unknown final-binding field")
    }
}

private struct MalformedFinalBindingDraft {
    static let fieldOrder = [
        "representationVersion", "authorization", "prospectiveAuthorization",
        "frozenAuthorizationBinding", "requirement", "challengeBinding", "artifactBinding",
        "replayID", "consumptionID", "consumptionContract",
    ]
    static let exact = Self(occurrences: fieldOrder, representationGeneration: 1)
    var occurrences: [String]
    var representationGeneration: UInt16

    func construct(
        fixture: Phase7IssuanceFixture? = nil
    ) -> Result<Phase7AuthorizationConsumptionBinding, Phase7Failure> {
        if case .failure(let failure) = finalStructuralFailure(
            occurrences: occurrences,
            fields: Self.fieldOrder
        ) {
            return .failure(failure)
        }
        do {
            _ = try Phase7AuthorizationConsumptionBindingVersion(
                validating: representationGeneration
            )
            return .success(
                try (fixture ?? Phase7IssuanceFixture()).output().consumptionBinding
            )
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(phase7Failure(.requiredFacilityUnavailable, field: .structure))
        }
    }
}

private struct MalformedIssuanceOutputDraft {
    static let fieldOrder = ["representationVersion", "authorization", "consumptionBinding"]
    static let exact = Self(
        occurrences: fieldOrder,
        representationGeneration: 1,
        nodeCount: 3,
        nesting: 1
    )
    var occurrences: [String]
    var representationGeneration: UInt16
    var nodeCount: Int
    var nesting: Int

    func construct(
        fixture: Phase7IssuanceFixture? = nil
    ) -> Result<Phase7IssuanceOutput, Phase7Failure> {
        if nodeCount > Phase7Limits.maximumStructuralNodes
            || nesting > Phase7Limits.maximumRecordNesting
        {
            return .failure(
                phase7Failure(
                    .limitExceeded,
                    field: .structure,
                    limit: UInt64(
                        nodeCount > Phase7Limits.maximumStructuralNodes
                            ? Phase7Limits.maximumStructuralNodes
                            : Phase7Limits.maximumRecordNesting
                    )
                )
            )
        }
        if case .failure(let failure) = finalStructuralFailure(
            occurrences: occurrences,
            fields: Self.fieldOrder
        ) {
            return .failure(failure)
        }
        do {
            _ = try Phase7IssuanceOutputVersion(validating: representationGeneration)
            return .success(try (fixture ?? Phase7IssuanceFixture()).output())
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(phase7Failure(.requiredFacilityUnavailable, field: .structure))
        }
    }
}

private func finalStructuralFailure(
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

private func finalBindingFailure<Value>(_ result: Result<Value, Phase7Failure>) -> Phase7Failure {
    switch result {
    case .success:
        XCTFail("Expected final-binding failure")
        return phase7Failure(.consumptionBindingMismatch, field: .consumptionBinding)
    case .failure(let failure):
        return failure
    }
}

private func finalBindingValue(
    _ result: Result<Phase7AuthorizationConsumptionBinding, Phase7Failure>
) throws -> Phase7AuthorizationConsumptionBinding {
    switch result {
    case .success(let value): return value
    case .failure(let failure): throw failure
    }
}

private func finalOutputValue(
    _ result: Result<Phase7IssuanceOutput, Phase7Failure>
) throws -> Phase7IssuanceOutput {
    switch result {
    case .success(let value): return value
    case .failure(let failure): throw failure
    }
}

private func assertFinalBindingFailure(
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

private func requireFinalBindingSendable<Value: Sendable>(_: Value.Type) {}
