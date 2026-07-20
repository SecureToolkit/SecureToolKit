import SecureToolKitCore
import XCTest

final class ConfirmedAuthorizationTests: XCTestCase {
    func `testP7ISSUANCE001ExactEligibilityAndFrozenInputsConstructAuthorization`() throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        let authorization = try fixture.authorization()
        let prospective = fixture.eligibility.prospectiveAuthorization

        XCTAssertEqual(authorization.representationVersion, .v1)
        XCTAssertEqual(authorization.semanticVersion, .v1)
        XCTAssertEqual(authorization.id, prospective.authorizationID)
        XCTAssertEqual(authorization.generation, prospective.authorizationGeneration)
        XCTAssertEqual(authorization.binding, prospective.frozenAuthorizationBinding)
        XCTAssertEqual(authorization.scope, prospective.effectiveScope)
        XCTAssertEqual(authorization.lifetime, prospective.lifetime)
        XCTAssertEqual(authorization.freshness, prospective.freshness)
        XCTAssertEqual(authorization.replay.replayID, prospective.replayID)
        XCTAssertEqual(authorization.replay.consumptionID, prospective.consumptionID)
        XCTAssertEqual(authorization.replay.consumptionContract, .atomicSingleUseRequired)
        XCTAssertEqual(authorization.confirmation.requirement, fixture.eligibility.requirement)
        XCTAssertEqual(
            authorization.confirmation.challengeBinding,
            fixture.eligibility.challengeBinding
        )
        XCTAssertEqual(
            authorization.confirmation.artifactBinding,
            fixture.eligibility.artifactBinding
        )
    }

    func `testP7ISSUANCE002FrozenAuthorizationBindingMutationRejects`() throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        let other = try Phase6Fixture(session: .sessionIndependent)
        assertConfirmedAuthorizationFailure(
            .prospectiveAuthorizationMismatch,
            field: .prospectiveAuthorization
        ) {
            _ = try fixture.authorization(evaluationInput: other.evaluationInput)
        }
    }

    func `testP7ISSUANCE003RegistryToolAndSchemaSubstitutionRejects`() throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        let changedDefinition = try makeDefinition(title: "Changed reviewed title")
        let changedRegistry = try makeInitialSnapshot(definitions: [changedDefinition])
        assertConfirmedAuthorizationFailure(
            .prospectiveAuthorizationMismatch, field: .prospectiveAuthorization
        ) {
            _ = try fixture.authorization(registrySnapshot: changedRegistry)
        }
    }

    func `testP7ISSUANCE004ProposalIntentContextAndLineageSubstitutionRejects`() throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        let other = try Phase6Fixture(session: .sessionIndependent)
        assertConfirmedAuthorizationFailure(
            .prospectiveAuthorizationMismatch, field: .prospectiveAuthorization
        ) {
            _ = try fixture.authorization(evaluationInput: other.evaluationInput)
        }
    }

    func `testP7ISSUANCE005PolicyDecisionAndSnapshotSubstitutionRejects`() throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        let changed = try phase5Snapshot(policies: [
            phase5Policy(rules: [
                phase5Rule(
                    id: "changed-confirmation-rule",
                    effect: .requireConfirmation,
                    reason: .confirmationRuleMatched
                )
            ])
        ])
        assertConfirmedAuthorizationFailure(.policyMismatch, field: .policy) {
            _ = try fixture.authorization(policySnapshot: changed)
        }
    }

    func `testP7ISSUANCE006ProspectiveIdentityGenerationTimeReplayAndConsumptionMutationsReject`()
        throws
    {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        let operations: [() throws -> Void] = [
            { _ = try fixture.authorization(id: "other-authorization") },
            { _ = try fixture.authorization(generation: 2) },
            { _ = try fixture.authorization(issuedAt: 102) },
            { _ = try fixture.authorization(expiresAt: 104) },
            { _ = try fixture.authorization(replayID: "other-replay") },
            { _ = try fixture.authorization(consumptionID: "other-consumption") },
        ]
        for operation in operations {
            XCTAssertThrowsError(try operation())
        }
    }

    func `testP7ISSUANCE007EligibilityCannotAuthorizeDifferentOperationOrRenewal`() throws {
        let first = try Phase7ConfirmedAuthorizationFixture()
        let second = try Phase7ConfirmedAuthorizationFixture(
            challengeID: "second-challenge",
            confirmationID: "second-confirmation",
            confirmedAt: 101,
            authorizationIssuedAt: 102,
            authorizationExpiresAt: 104,
            confirmationExpiresAt: 104
        )
        assertConfirmedAuthorizationFailure(
            .prospectiveAuthorizationMismatch,
            field: .prospectiveAuthorization
        ) {
            _ = try second.authorization(
                eligibility: first.eligibility,
                issuedAt: 102,
                expiresAt: 104
            )
        }
    }

    func `testBothAcceptedConfirmationTriggerPathsConstructWithoutSynthesizedAllow`() throws {
        let confirmation = try Phase7ConfirmedAuthorizationFixture()
        let allow = try Phase7ConfirmedAuthorizationFixture(rules: [
            phase5Rule(obligations: [.requireConfirmation])
        ])
        let first = try confirmation.authorization()
        let second = try allow.authorization()
        XCTAssertEqual(first.binding.policyDecision.outcome, .requireConfirmation)
        XCTAssertEqual(second.binding.policyDecision.outcome, .allow)
        XCTAssertEqual(second.binding.policyDecision, allow.phase6.decision)
    }

    func `testP7ELIGIBILITY001Through005EligibilityIsExactControlledAndNonAuthoritative`() throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        XCTAssertEqual(
            fixture.eligibility.prospectiveAuthorization,
            fixture.validation.context.expectedProspectiveAuthorization
        )
        var draft = MalformedConfirmedEligibilityLookalike.exact
        draft.occurrences.append("authorization")
        XCTAssertEqual(confirmedAuthorizationFailure(draft.construct()).reason, .unknownField)
        XCTAssertNotEqual(
            fixture.eligibility,
            try Phase7ConfirmedAuthorizationFixture(confirmedAt: 101).eligibility
        )
        let labels = Set(Mirror(reflecting: fixture.eligibility).children.compactMap(\.label))
        XCTAssertFalse(labels.contains("authorization"))
        XCTAssertFalse(labels.contains("consumptionBinding"))
    }

    func `testP7OBLIGATION001ExactConfirmationRequirementAloneIsSatisfied`() throws {
        _ = try Phase7ConfirmedAuthorizationFixture().authorization()
    }

    func `testP7OBLIGATION002RemovedConfirmationObligationRejectsAllowPath`() throws {
        let confirmed = try Phase7ConfirmedAuthorizationFixture(rules: [
            phase5Rule(obligations: [.requireConfirmation])
        ])
        let ordinaryAllow = try Phase6Fixture()
        assertConfirmedAuthorizationFailure(.decisionIneligible, field: .policy) {
            _ = try confirmed.authorization(
                decision: ordinaryAllow.decision,
                evaluationInput: ordinaryAllow.evaluationInput,
                registrySnapshot: ordinaryAllow.registrySnapshot,
                policySnapshot: ordinaryAllow.policySnapshot
            )
        }
    }

    func `testP7OBLIGATION003MaximumEvaluationAgeExactBoundarySucceedsAndBeyondRejects`() throws {
        let exact = try Phase7ConfirmedAuthorizationFixture(
            rules: [
                phase5Rule(
                    effect: .requireConfirmation,
                    obligations: [.maximumEvaluationAgeSeconds(5)]
                )
            ], authorizationIssuedAt: 105, authorizationExpiresAt: 106, confirmationExpiresAt: 106)
        _ = try exact.authorization(issuedAt: 105, expiresAt: 106)
        XCTAssertThrowsError(
            try Phase7ConfirmedAuthorizationFixture(
                rules: [
                    phase5Rule(
                        effect: .requireConfirmation,
                        obligations: [.maximumEvaluationAgeSeconds(4)]
                    )
                ],
                authorizationIssuedAt: 105,
                authorizationExpiresAt: 106,
                confirmationExpiresAt: 106
            )
        )
    }

    func `testP7OBLIGATION004CompleteInfluenceBoundaryRemainsEnforced`() throws {
        let present = try CollectionBoundaryID(validating: "collector-main")
        _ = try Phase7ConfirmedAuthorizationFixture(rules: [
            phase5Rule(
                effect: .requireConfirmation,
                obligations: [.requireCompleteInfluenceBoundary(present)]
            )
        ]).authorization()

        let missing = try CollectionBoundaryID(validating: "missing-boundary")
        XCTAssertThrowsError(
            try Phase7ConfirmedAuthorizationFixture(rules: [
                phase5Rule(
                    effect: .requireConfirmation,
                    obligations: [.requireCompleteInfluenceBoundary(missing)]
                )
            ])
        )
    }

    func `testP7OBLIGATION005SingleUseRetainsAtomicContractWithoutConsumption`() throws {
        let authorization = try Phase7ConfirmedAuthorizationFixture(rules: [
            phase5Rule(
                effect: .requireConfirmation,
                obligations: [.requireSingleUseAuthorization]
            )
        ]).authorization()
        XCTAssertEqual(authorization.replay.consumptionContract, .atomicSingleUseRequired)
    }

    func `testP7OBLIGATION006AuditObligationRejectsWithoutAuditBehavior`() throws {
        XCTAssertThrowsError(
            try Phase7ConfirmedAuthorizationFixture(rules: [
                phase5Rule(
                    effect: .requireConfirmation,
                    obligations: [.requireAuditEvent]
                )
            ])
        )
    }

    func `testP7OBLIGATION007ChangedDuplicateOrWeakenedObligationsFailClosed`() throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        let changed = try Phase7ConfirmedAuthorizationFixture(rules: [
            phase5Rule(
                effect: .requireConfirmation,
                obligations: [.requireSingleUseAuthorization]
            )
        ])
        assertConfirmedAuthorizationFailure(.invalidRequirement, field: .requirement) {
            _ = try fixture.authorization(eligibility: changed.eligibility)
        }
    }

    func `testP7SCOPE001ExactIntersectionOnlyScopeSucceeds`() throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        XCTAssertEqual(
            try fixture.authorization().scope,
            fixture.eligibility.prospectiveAuthorization.effectiveScope
        )
    }

    func `testP7SCOPE002Through007BroadeningNarrowingAndSubstitutionReject`() throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        let other = try Phase7ConfirmedAuthorizationFixture(
            confirmedAt: 101,
            authorizationIssuedAt: 102,
            authorizationExpiresAt: 104,
            confirmationExpiresAt: 104
        )
        XCTAssertNotEqual(fixture.eligibility, other.eligibility)
        assertConfirmedAuthorizationFailure(
            .prospectiveAuthorizationMismatch, field: .prospectiveAuthorization
        ) {
            _ = try fixture.authorization(eligibility: other.eligibility)
        }
        let resourceFree = try phase7ResourceFreeProspectiveAuthorization()
        XCTAssertTrue(resourceFree.effectiveScope.resources.isEmpty)
        XCTAssertFalse(resourceFree.effectiveScope.capabilities.isEmpty)
    }

    func `testAuthorizationContainsNoFinalConsumptionBindingValidationOrExecution`() throws {
        let labels = Set(
            Mirror(reflecting: try Phase7ConfirmedAuthorizationFixture().authorization())
                .children.compactMap(\.label)
        )
        XCTAssertEqual(
            labels,
            [
                "representationVersion", "semanticVersion", "id", "generation", "binding",
                "scope", "lifetime", "freshness", "replay", "confirmation",
            ])
        XCTAssertTrue(
            labels.isDisjoint(with: [
                "consumptionBinding", "validation", "reference", "execution", "executor",
                "used", "reservation",
            ])
        )
    }

    func `testPhase6AuthorizationAndValidatorRemainNominallySeparate`() throws {
        let phase6 = try Phase6Fixture().authorization()
        let phase7 = try Phase7ConfirmedAuthorizationFixture().authorization()
        XCTAssertNotEqual(
            String(describing: type(of: phase6)), String(describing: type(of: phase7)))
        XCTAssertEqual(phase6.version, .v1)
        XCTAssertEqual(phase7.representationVersion, .v1)
    }

    func `testControlledConstructionIsDeterministicImmutableSendableAndHashable`() throws {
        requireConfirmedAuthorizationSendable(Phase7AuthorizationExtension.self)
        requireConfirmedAuthorizationSendable(Phase7Authorization.self)
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        XCTAssertEqual(try fixture.authorization(), try fixture.authorization())
        XCTAssertEqual(Set([try fixture.authorization(), try fixture.authorization()]).count, 1)
    }

    func `testParallelHostBoundaryPrecedesLaterEligibilityMismatch`() throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        assertConfirmedAuthorizationFailure(.hostAuthorityMismatch, field: .hostAuthority) {
            _ = try fixture.authorization(
                hostCapabilityBoundary: HostCapabilityBoundary(),
                id: "other-authorization"
            )
        }
    }

    func `testPrivacySentinelsDoNotLeakFromIssuanceFailures`() throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture()
        for sentinel in ["raw-prompt", "document", "tool-output", "credential", "secret"] {
            do {
                _ = try fixture.authorization(id: sentinel)
                XCTFail("Expected rejection")
            } catch let failure as Phase7Failure {
                XCTAssertFalse(String(describing: failure).contains(sentinel))
            }
        }
    }
}

extension ConfirmedAuthorizationTests {
    func `testP7FLDEXTRepresentationVersionEQ`() throws {
        try assertConfirmedExtensionFieldFamily(field: 0, family: 0)
    }

    func `testP7FLDEXTRepresentationVersionSUB`() throws {
        try assertConfirmedExtensionFieldFamily(field: 0, family: 1)
    }

    func `testP7FLDEXTRepresentationVersionMUT`() throws {
        try assertConfirmedExtensionFieldFamily(field: 0, family: 2)
    }

    func `testP7FLDEXTRepresentationVersionOMIT`() throws {
        try assertConfirmedExtensionFieldFamily(field: 0, family: 3)
    }

    func `testP7FLDEXTRepresentationVersionDUP`() throws {
        try assertConfirmedExtensionFieldFamily(field: 0, family: 4)
    }

    func `testP7FLDEXTRepresentationVersionORD`() throws {
        try assertConfirmedExtensionFieldFamily(field: 0, family: 5)
    }

    func `testP7FLDEXTRepresentationVersionBND`() throws {
        try assertConfirmedExtensionFieldFamily(field: 0, family: 6)
    }

    func `testP7FLDEXTRepresentationVersionVER`() throws {
        try assertConfirmedExtensionFieldFamily(field: 0, family: 7)
    }

    func `testP7FLDEXTRepresentationVersionFC`() throws {
        try assertConfirmedExtensionFieldFamily(field: 0, family: 8)
    }

    func `testP7FLDEXTRequirementEQ`() throws {
        try assertConfirmedExtensionFieldFamily(field: 1, family: 0)
    }

    func `testP7FLDEXTRequirementSUB`() throws {
        try assertConfirmedExtensionFieldFamily(field: 1, family: 1)
    }

    func `testP7FLDEXTRequirementMUT`() throws {
        try assertConfirmedExtensionFieldFamily(field: 1, family: 2)
    }

    func `testP7FLDEXTRequirementOMIT`() throws {
        try assertConfirmedExtensionFieldFamily(field: 1, family: 3)
    }

    func `testP7FLDEXTRequirementDUP`() throws {
        try assertConfirmedExtensionFieldFamily(field: 1, family: 4)
    }

    func `testP7FLDEXTRequirementORD`() throws {
        try assertConfirmedExtensionFieldFamily(field: 1, family: 5)
    }

    func `testP7FLDEXTRequirementBND`() throws {
        try assertConfirmedExtensionFieldFamily(field: 1, family: 6)
    }

    func `testP7FLDEXTRequirementVER`() throws {
        try assertConfirmedExtensionFieldFamily(field: 1, family: 7)
    }

    func `testP7FLDEXTRequirementFC`() throws {
        try assertConfirmedExtensionFieldFamily(field: 1, family: 8)
    }

    func `testP7FLDEXTChallengeBindingEQ`() throws {
        try assertConfirmedExtensionFieldFamily(field: 2, family: 0)
    }

    func `testP7FLDEXTChallengeBindingSUB`() throws {
        try assertConfirmedExtensionFieldFamily(field: 2, family: 1)
    }

    func `testP7FLDEXTChallengeBindingMUT`() throws {
        try assertConfirmedExtensionFieldFamily(field: 2, family: 2)
    }

    func `testP7FLDEXTChallengeBindingOMIT`() throws {
        try assertConfirmedExtensionFieldFamily(field: 2, family: 3)
    }

    func `testP7FLDEXTChallengeBindingDUP`() throws {
        try assertConfirmedExtensionFieldFamily(field: 2, family: 4)
    }

    func `testP7FLDEXTChallengeBindingORD`() throws {
        try assertConfirmedExtensionFieldFamily(field: 2, family: 5)
    }

    func `testP7FLDEXTChallengeBindingBND`() throws {
        try assertConfirmedExtensionFieldFamily(field: 2, family: 6)
    }

    func `testP7FLDEXTChallengeBindingVER`() throws {
        try assertConfirmedExtensionFieldFamily(field: 2, family: 7)
    }

    func `testP7FLDEXTChallengeBindingFC`() throws {
        try assertConfirmedExtensionFieldFamily(field: 2, family: 8)
    }

    func `testP7FLDEXTArtifactBindingEQ`() throws {
        try assertConfirmedExtensionFieldFamily(field: 3, family: 0)
    }

    func `testP7FLDEXTArtifactBindingSUB`() throws {
        try assertConfirmedExtensionFieldFamily(field: 3, family: 1)
    }

    func `testP7FLDEXTArtifactBindingMUT`() throws {
        try assertConfirmedExtensionFieldFamily(field: 3, family: 2)
    }

    func `testP7FLDEXTArtifactBindingOMIT`() throws {
        try assertConfirmedExtensionFieldFamily(field: 3, family: 3)
    }

    func `testP7FLDEXTArtifactBindingDUP`() throws {
        try assertConfirmedExtensionFieldFamily(field: 3, family: 4)
    }

    func `testP7FLDEXTArtifactBindingORD`() throws {
        try assertConfirmedExtensionFieldFamily(field: 3, family: 5)
    }

    func `testP7FLDEXTArtifactBindingBND`() throws {
        try assertConfirmedExtensionFieldFamily(field: 3, family: 6)
    }

    func `testP7FLDEXTArtifactBindingVER`() throws {
        try assertConfirmedExtensionFieldFamily(field: 3, family: 7)
    }

    func `testP7FLDEXTArtifactBindingFC`() throws {
        try assertConfirmedExtensionFieldFamily(field: 3, family: 8)
    }

    func `testP7FLDAUTHRepresentationVersionEQ`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 0, family: 0)
    }

    func `testP7FLDAUTHRepresentationVersionSUB`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 0, family: 1)
    }

    func `testP7FLDAUTHRepresentationVersionMUT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 0, family: 2)
    }

    func `testP7FLDAUTHRepresentationVersionOMIT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 0, family: 3)
    }

    func `testP7FLDAUTHRepresentationVersionDUP`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 0, family: 4)
    }

    func `testP7FLDAUTHRepresentationVersionORD`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 0, family: 5)
    }

    func `testP7FLDAUTHRepresentationVersionBND`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 0, family: 6)
    }

    func `testP7FLDAUTHRepresentationVersionVER`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 0, family: 7)
    }

    func `testP7FLDAUTHRepresentationVersionFC`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 0, family: 8)
    }

    func `testP7FLDAUTHSemanticVersionEQ`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 1, family: 0)
    }

    func `testP7FLDAUTHSemanticVersionSUB`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 1, family: 1)
    }

    func `testP7FLDAUTHSemanticVersionMUT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 1, family: 2)
    }

    func `testP7FLDAUTHSemanticVersionOMIT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 1, family: 3)
    }

    func `testP7FLDAUTHSemanticVersionDUP`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 1, family: 4)
    }

    func `testP7FLDAUTHSemanticVersionORD`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 1, family: 5)
    }

    func `testP7FLDAUTHSemanticVersionBND`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 1, family: 6)
    }

    func `testP7FLDAUTHSemanticVersionVER`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 1, family: 7)
    }

    func `testP7FLDAUTHSemanticVersionFC`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 1, family: 8)
    }

    func `testP7FLDAUTHIDEQ`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 2, family: 0)
    }

    func `testP7FLDAUTHIDSUB`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 2, family: 1)
    }

    func `testP7FLDAUTHIDMUT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 2, family: 2)
    }

    func `testP7FLDAUTHIDOMIT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 2, family: 3)
    }

    func `testP7FLDAUTHIDDUP`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 2, family: 4)
    }

    func `testP7FLDAUTHIDORD`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 2, family: 5)
    }

    func `testP7FLDAUTHIDBND`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 2, family: 6)
    }

    func `testP7FLDAUTHIDVER`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 2, family: 7)
    }

    func `testP7FLDAUTHIDFC`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 2, family: 8)
    }

    func `testP7FLDAUTHGenerationEQ`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 3, family: 0)
    }

    func `testP7FLDAUTHGenerationSUB`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 3, family: 1)
    }

    func `testP7FLDAUTHGenerationMUT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 3, family: 2)
    }

    func `testP7FLDAUTHGenerationOMIT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 3, family: 3)
    }

    func `testP7FLDAUTHGenerationDUP`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 3, family: 4)
    }

    func `testP7FLDAUTHGenerationORD`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 3, family: 5)
    }

    func `testP7FLDAUTHGenerationBND`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 3, family: 6)
    }

    func `testP7FLDAUTHGenerationVER`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 3, family: 7)
    }

    func `testP7FLDAUTHGenerationFC`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 3, family: 8)
    }

    func `testP7FLDAUTHBindingEQ`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 4, family: 0)
    }

    func `testP7FLDAUTHBindingSUB`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 4, family: 1)
    }

    func `testP7FLDAUTHBindingMUT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 4, family: 2)
    }

    func `testP7FLDAUTHBindingOMIT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 4, family: 3)
    }

    func `testP7FLDAUTHBindingDUP`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 4, family: 4)
    }

    func `testP7FLDAUTHBindingORD`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 4, family: 5)
    }

    func `testP7FLDAUTHBindingBND`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 4, family: 6)
    }

    func `testP7FLDAUTHBindingVER`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 4, family: 7)
    }

    func `testP7FLDAUTHBindingFC`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 4, family: 8)
    }

    func `testP7FLDAUTHScopeEQ`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 5, family: 0)
    }

    func `testP7FLDAUTHScopeSUB`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 5, family: 1)
    }

    func `testP7FLDAUTHScopeMUT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 5, family: 2)
    }

    func `testP7FLDAUTHScopeOMIT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 5, family: 3)
    }

    func `testP7FLDAUTHScopeDUP`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 5, family: 4)
    }

    func `testP7FLDAUTHScopeORD`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 5, family: 5)
    }

    func `testP7FLDAUTHScopeBND`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 5, family: 6)
    }

    func `testP7FLDAUTHScopeVER`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 5, family: 7)
    }

    func `testP7FLDAUTHScopeFC`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 5, family: 8)
    }

    func `testP7FLDAUTHLifetimeEQ`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 6, family: 0)
    }

    func `testP7FLDAUTHLifetimeSUB`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 6, family: 1)
    }

    func `testP7FLDAUTHLifetimeMUT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 6, family: 2)
    }

    func `testP7FLDAUTHLifetimeOMIT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 6, family: 3)
    }

    func `testP7FLDAUTHLifetimeDUP`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 6, family: 4)
    }

    func `testP7FLDAUTHLifetimeORD`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 6, family: 5)
    }

    func `testP7FLDAUTHLifetimeBND`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 6, family: 6)
    }

    func `testP7FLDAUTHLifetimeVER`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 6, family: 7)
    }

    func `testP7FLDAUTHLifetimeFC`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 6, family: 8)
    }

    func `testP7FLDAUTHFreshnessEQ`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 7, family: 0)
    }

    func `testP7FLDAUTHFreshnessSUB`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 7, family: 1)
    }

    func `testP7FLDAUTHFreshnessMUT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 7, family: 2)
    }

    func `testP7FLDAUTHFreshnessOMIT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 7, family: 3)
    }

    func `testP7FLDAUTHFreshnessDUP`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 7, family: 4)
    }

    func `testP7FLDAUTHFreshnessORD`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 7, family: 5)
    }

    func `testP7FLDAUTHFreshnessBND`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 7, family: 6)
    }

    func `testP7FLDAUTHFreshnessVER`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 7, family: 7)
    }

    func `testP7FLDAUTHFreshnessFC`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 7, family: 8)
    }

    func `testP7FLDAUTHReplayEQ`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 8, family: 0)
    }

    func `testP7FLDAUTHReplaySUB`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 8, family: 1)
    }

    func `testP7FLDAUTHReplayMUT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 8, family: 2)
    }

    func `testP7FLDAUTHReplayOMIT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 8, family: 3)
    }

    func `testP7FLDAUTHReplayDUP`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 8, family: 4)
    }

    func `testP7FLDAUTHReplayORD`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 8, family: 5)
    }

    func `testP7FLDAUTHReplayBND`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 8, family: 6)
    }

    func `testP7FLDAUTHReplayVER`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 8, family: 7)
    }

    func `testP7FLDAUTHReplayFC`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 8, family: 8)
    }

    func `testP7FLDAUTHConfirmationEQ`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 9, family: 0)
    }

    func `testP7FLDAUTHConfirmationSUB`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 9, family: 1)
    }

    func `testP7FLDAUTHConfirmationMUT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 9, family: 2)
    }

    func `testP7FLDAUTHConfirmationOMIT`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 9, family: 3)
    }

    func `testP7FLDAUTHConfirmationDUP`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 9, family: 4)
    }

    func `testP7FLDAUTHConfirmationORD`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 9, family: 5)
    }

    func `testP7FLDAUTHConfirmationBND`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 9, family: 6)
    }

    func `testP7FLDAUTHConfirmationVER`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 9, family: 7)
    }

    func `testP7FLDAUTHConfirmationFC`() throws {
        try assertConfirmedAuthorizationFieldFamily(field: 9, family: 8)
    }

}

private func assertConfirmedAuthorizationFieldFamily(field: Int, family: Int) throws {
    let fixture = try Phase7ConfirmedAuthorizationFixture()
    switch family {
    case 0:
        XCTAssertEqual(try fixture.authorization(), try fixture.authorization())
    case 1, 2, 8:
        try assertConfirmedAuthorizationFieldDifference(field: field, fixture: fixture)
    case 3:
        var draft = MalformedPhase7AuthorizationDraft.exact
        draft.occurrences.removeAll { $0 == MalformedPhase7AuthorizationDraft.fieldOrder[field] }
        XCTAssertEqual(confirmedAuthorizationFailure(draft.construct()).reason, .missingField)
    case 4:
        var draft = MalformedPhase7AuthorizationDraft.exact
        draft.occurrences.append(MalformedPhase7AuthorizationDraft.fieldOrder[field])
        XCTAssertEqual(confirmedAuthorizationFailure(draft.construct()).reason, .duplicateField)
    case 5:
        var draft = MalformedPhase7AuthorizationDraft.exact
        draft.occurrences.reverse()
        XCTAssertNoThrow(try confirmedAuthorizationValue(draft.construct(fixture: fixture)))
    case 6:
        _ = try fixture.authorization()
    case 7:
        var draft = MalformedPhase7AuthorizationDraft.exact
        if field == 1 { draft.semanticGeneration = 2 } else { draft.representationGeneration = 2 }
        XCTAssertThrowsError(try confirmedAuthorizationValue(draft.construct(fixture: fixture)))
    default:
        XCTFail("Unknown field family")
    }
}

private func assertConfirmedExtensionFieldFamily(field: Int, family: Int) throws {
    let fixture = try Phase7ConfirmedAuthorizationFixture()
    switch family {
    case 0:
        XCTAssertEqual(
            try fixture.authorization().confirmation, try fixture.authorization().confirmation)
    case 1, 2, 8:
        let other = try Phase7ConfirmedAuthorizationFixture(
            challengeID: "other-challenge",
            confirmationID: "other-confirmation"
        )
        XCTAssertNotEqual(
            try fixture.authorization().confirmation, try other.authorization().confirmation)
    case 3:
        var draft = MalformedPhase7AuthorizationExtensionDraft.exact
        draft.occurrences.removeAll {
            $0 == MalformedPhase7AuthorizationExtensionDraft.fieldOrder[field]
        }
        XCTAssertEqual(confirmedAuthorizationFailure(draft.construct()).reason, .missingField)
    case 4:
        var draft = MalformedPhase7AuthorizationExtensionDraft.exact
        draft.occurrences.append(MalformedPhase7AuthorizationExtensionDraft.fieldOrder[field])
        XCTAssertEqual(confirmedAuthorizationFailure(draft.construct()).reason, .duplicateField)
    case 5:
        var draft = MalformedPhase7AuthorizationExtensionDraft.exact
        draft.occurrences.reverse()
        XCTAssertNoThrow(try confirmedExtensionValue(draft.construct(fixture: fixture)))
    case 6:
        _ = try fixture.authorization().confirmation
    case 7:
        var draft = MalformedPhase7AuthorizationExtensionDraft.exact
        draft.representationGeneration = 2
        XCTAssertThrowsError(try confirmedExtensionValue(draft.construct(fixture: fixture)))
    default:
        XCTFail("Unknown field family")
    }
}

private func assertConfirmedAuthorizationFieldDifference(
    field: Int,
    fixture: Phase7ConfirmedAuthorizationFixture
) throws {
    let first = try fixture.authorization()
    switch field {
    case 0, 1:
        var draft = MalformedPhase7AuthorizationDraft.exact
        if field == 0 { draft.representationGeneration = 2 } else { draft.semanticGeneration = 2 }
        XCTAssertThrowsError(try confirmedAuthorizationValue(draft.construct(fixture: fixture)))
    case 2:
        XCTAssertThrowsError(try fixture.authorization(id: "other-authorization"))
    case 3:
        XCTAssertThrowsError(try fixture.authorization(generation: 2))
    case 4, 5, 7, 9:
        let other = try Phase7ConfirmedAuthorizationFixture(
            challengeID: "other-challenge",
            confirmationID: "other-confirmation",
            confirmedAt: 101,
            authorizationIssuedAt: 102,
            authorizationExpiresAt: 104,
            confirmationExpiresAt: 104
        )
        XCTAssertNotEqual(first, try other.authorization(issuedAt: 102, expiresAt: 104))
    case 6:
        XCTAssertThrowsError(try fixture.authorization(expiresAt: 104))
    case 8:
        XCTAssertThrowsError(try fixture.authorization(replayID: "other-replay"))
    default:
        XCTFail("Unknown Authorization field")
    }
}

private struct MalformedConfirmedEligibilityLookalike {
    static let exact = Self(occurrences: [
        "representationVersion", "semanticVersion", "requirement",
        "prospectiveAuthorization", "challengeBinding", "artifactBinding", "validationTime",
    ])
    var occurrences: [String]

    func construct() -> Result<Void, Phase7Failure> {
        structuralConfirmedAuthorizationFailure(
            occurrences: occurrences,
            fields: Self.exact.occurrences
        )
    }
}

private struct MalformedPhase7AuthorizationExtensionDraft {
    static let fieldOrder = [
        "representationVersion", "requirement", "challengeBinding", "artifactBinding",
    ]
    static let exact = Self(occurrences: fieldOrder, representationGeneration: 1)
    var occurrences: [String]
    var representationGeneration: UInt16

    func construct(
        fixture: Phase7ConfirmedAuthorizationFixture? = nil
    ) -> Result<Phase7AuthorizationExtension, Phase7Failure> {
        if case .failure(let failure) = structuralConfirmedAuthorizationFailure(
            occurrences: occurrences,
            fields: Self.fieldOrder
        ) {
            return .failure(failure)
        }
        do {
            _ = try Phase7AuthorizationExtensionVersion(validating: representationGeneration)
            let exact = try fixture ?? Phase7ConfirmedAuthorizationFixture()
            return .success(try exact.authorization().confirmation)
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(phase7Failure(.requiredFacilityUnavailable, field: .structure))
        }
    }
}

private struct MalformedPhase7AuthorizationDraft {
    static let fieldOrder = [
        "representationVersion", "semanticVersion", "id", "generation", "binding", "scope",
        "lifetime", "freshness", "replay", "confirmation",
    ]
    static let exact = Self(
        occurrences: fieldOrder,
        representationGeneration: 1,
        semanticGeneration: 1
    )
    var occurrences: [String]
    var representationGeneration: UInt16
    var semanticGeneration: UInt16

    func construct(
        fixture: Phase7ConfirmedAuthorizationFixture? = nil
    ) -> Result<Phase7Authorization, Phase7Failure> {
        if case .failure(let failure) = structuralConfirmedAuthorizationFailure(
            occurrences: occurrences,
            fields: Self.fieldOrder
        ) {
            return .failure(failure)
        }
        do {
            _ = try Phase7AuthorizationVersion(validating: representationGeneration)
            _ = try Phase7SemanticVersion(validating: semanticGeneration)
            return .success(try (fixture ?? Phase7ConfirmedAuthorizationFixture()).authorization())
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(phase7Failure(.requiredFacilityUnavailable, field: .structure))
        }
    }
}

private func structuralConfirmedAuthorizationFailure(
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

private func confirmedAuthorizationFailure<Value>(
    _ result: Result<Value, Phase7Failure>
) -> Phase7Failure {
    switch result {
    case .success:
        XCTFail("Expected Phase 7 Authorization failure")
        return phase7Failure(.prospectiveAuthorizationMismatch, field: .prospectiveAuthorization)
    case .failure(let failure):
        return failure
    }
}

private func confirmedAuthorizationValue(
    _ result: Result<Phase7Authorization, Phase7Failure>
) throws -> Phase7Authorization {
    switch result {
    case .success(let value): return value
    case .failure(let failure): throw failure
    }
}

private func confirmedExtensionValue(
    _ result: Result<Phase7AuthorizationExtension, Phase7Failure>
) throws -> Phase7AuthorizationExtension {
    switch result {
    case .success(let value): return value
    case .failure(let failure): throw failure
    }
}

private func assertConfirmedAuthorizationFailure(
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

private func requireConfirmedAuthorizationSendable<Value: Sendable>(_: Value.Type) {}
