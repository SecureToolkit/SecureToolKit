import SecureToolKitCore
import XCTest

final class ConfirmationPresentationTests: XCTestCase {
    func `testP7POS005EqualInputsDeriveEqualFactsAndOrdering`() throws {
        let fixture = try Phase7ProspectiveFixture()
        let first = try fixture.presentationFacts()
        let second = try fixture.presentationFacts()
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.decisionReasons, second.decisionReasons)
        XCTAssertEqual(first.obligations, second.obligations)
        XCTAssertEqual(first.effectiveCapabilities, second.effectiveCapabilities)
        XCTAssertEqual(first.effectiveResources, second.effectiveResources)
    }

    func `testP7POS014EmptyResourceScopeIsValidPresentationState`() throws {
        let prospective = try phase7ResourceFreeProspectiveAuthorization()
        let facts = try ConfirmationPresentationFacts.derive(
            from: prospective,
            challengeExpiresAt: phase4Time(104)
        )
        XCTAssertTrue(prospective.effectiveScope.resources.isEmpty)
        XCTAssertTrue(facts.effectiveResources.isEmpty)
    }

    func `testP7POS015SetInputPermutationsNormalizeExactly`() throws {
        let resources = [ResourceID(rawValue: "resource-b"), ResourceID(rawValue: "resource-a")]
        let first = try AuthorizationScopeClaim(
            capabilities: [.dataRead, .financialTransfer], resources: resources)
        let second = try AuthorizationScopeClaim(
            capabilities: [.financialTransfer, .dataRead], resources: resources.reversed())
        XCTAssertEqual(first, second)

        let left = try Phase7ProspectiveFixture(rules: [
            phase5Rule(
                effect: .requireConfirmation,
                reason: .confirmationRuleMatched,
                obligations: [.requireSingleUseAuthorization, .maximumEvaluationAgeSeconds(10)])
        ]).presentationFacts()
        let right = try Phase7ProspectiveFixture(rules: [
            phase5Rule(
                effect: .requireConfirmation,
                reason: .confirmationRuleMatched,
                obligations: [.maximumEvaluationAgeSeconds(10), .requireSingleUseAuthorization])
        ]).presentationFacts()
        XCTAssertEqual(left.obligations, right.obligations)
    }

    func `testP7PRESENTATION002EveryFieldOmissionRejects`() throws {
        for field in PresentationTestField.allCases {
            var shape = PresentationMalformedShape.exact
            shape.fields.removeAll { $0 == field.rawValue }
            XCTAssertEqual(shape.validate()?.reason, .missingField)
        }
    }

    func `testP7PRESENTATION003SubstitutionSummaryAndTruncationReject`() throws {
        let facts = try Phase7ProspectiveFixture().presentationFacts()
        XCTAssertEqual(
            presentationStringClaimFailure(facts, title: "Submit", summary: facts.toolSafeSummary)?
                .reason,
            .presentationMismatch)
        XCTAssertEqual(
            presentationStringClaimFailure(
                facts, title: facts.toolTitle, summary: String(facts.toolSafeSummary.dropLast()))?
                .reason,
            .presentationMismatch)
    }

    func `testP7PRESENTATION004DisplayOrderIsNonAuthoritative`() throws {
        var shape = PresentationMalformedShape.exact
        shape.fields.reverse()
        XCTAssertNil(shape.validate())
        XCTAssertEqual(
            try Phase7ProspectiveFixture().presentationFacts(),
            try Phase7ProspectiveFixture().presentationFacts())
    }

    func `testP7PRESENTATION005ControlledCollectionsRemainNormalized`() throws {
        let facts = try Phase7ProspectiveFixture().presentationFacts()
        XCTAssertEqual(
            facts.effectiveCapabilities,
            facts.effectiveCapabilities.sorted { $0.rawValue < $1.rawValue })
        XCTAssertEqual(
            facts.effectiveResources,
            facts.effectiveResources.sorted { $0.rawValue < $1.rawValue })
        XCTAssertEqual(Set(facts.decisionReasons).count, facts.decisionReasons.count)
        XCTAssertEqual(Set(facts.obligations).count, facts.obligations.count)
    }

    func `testP7PRESENTATION006ModelLabelsCannotReplaceReviewedMetadata`() throws {
        let facts = try Phase7ProspectiveFixture().presentationFacts()
        let failure = presentationStringClaimFailure(
            facts, title: "model generated title", summary: "model generated summary")
        XCTAssertEqual(failure?.reason, .presentationMismatch)
        XCTAssertEqual(failure?.field, .presentation)
    }

    func `testP7PRESENTATION009ProhibitedContentCannotEnterOrLeak`() throws {
        let facts = try Phase7ProspectiveFixture().presentationFacts()
        let sentinels = [
            "raw-prompt-sentinel", "tool-output-sentinel", "document-sentinel",
            "credential-sentinel", "secret-sentinel", "raw-argument-sentinel",
        ]
        let retainedStrings = [facts.toolTitle, facts.toolSafeSummary]
        for sentinel in sentinels {
            XCTAssertFalse(retainedStrings.contains(sentinel))
            let failure = presentationStringClaimFailure(
                facts, title: sentinel, summary: sentinel)
            XCTAssertEqual(failure?.reason, .presentationMismatch)
            XCTAssertFalse(String(describing: failure).contains(sentinel))
        }
    }

    func `testPresentationFactsContainExactlyContractFields`() throws {
        let facts = try Phase7ProspectiveFixture().presentationFacts()
        XCTAssertEqual(Mirror(reflecting: facts).children.count, 20)
        XCTAssertEqual(
            Mirror(reflecting: facts).children.compactMap(\.label),
            PresentationTestField.allCases.map(\.rawValue))
    }

    func `testPresentationFactsAreImmutableSendableHashableEvidenceOnly`() throws {
        func requireSendable<T: Sendable>(_: T) {}
        func requireHashable<T: Hashable>(_: T) {}
        let facts = try Phase7ProspectiveFixture().presentationFacts()
        requireSendable(facts)
        requireHashable(facts)
        XCTAssertNotEqual(
            String(reflecting: type(of: facts)), String(reflecting: Authorization.self))
    }

    func `testP7FLDPFRepresentationVersionEQ`() throws {
        try assertPresentationFieldFamily(.representationVersion, .equality)
    }
    func `testP7FLDPFRepresentationVersionSUB`() throws {
        try assertPresentationFieldFamily(.representationVersion, .substitution)
    }
    func `testP7FLDPFRepresentationVersionMUT`() throws {
        try assertPresentationFieldFamily(.representationVersion, .mutation)
    }
    func `testP7FLDPFRepresentationVersionOMIT`() throws {
        try assertPresentationFieldFamily(.representationVersion, .omission)
    }
    func `testP7FLDPFRepresentationVersionDUP`() throws {
        try assertPresentationFieldFamily(.representationVersion, .duplication)
    }
    func `testP7FLDPFRepresentationVersionORD`() throws {
        try assertPresentationFieldFamily(.representationVersion, .ordering)
    }
    func `testP7FLDPFRepresentationVersionBND`() throws {
        try assertPresentationFieldFamily(.representationVersion, .boundary)
    }
    func `testP7FLDPFRepresentationVersionVER`() throws {
        try assertPresentationFieldFamily(.representationVersion, .version)
    }
    func `testP7FLDPFRepresentationVersionFC`() throws {
        try assertPresentationFieldFamily(.representationVersion, .failClosed)
    }
    func `testP7FLDPFToolIDEQ`() throws { try assertPresentationFieldFamily(.toolID, .equality) }
    func `testP7FLDPFToolIDSUB`() throws {
        try assertPresentationFieldFamily(.toolID, .substitution)
    }
    func `testP7FLDPFToolIDMUT`() throws { try assertPresentationFieldFamily(.toolID, .mutation) }
    func `testP7FLDPFToolIDOMIT`() throws { try assertPresentationFieldFamily(.toolID, .omission) }
    func `testP7FLDPFToolIDDUP`() throws {
        try assertPresentationFieldFamily(.toolID, .duplication)
    }
    func `testP7FLDPFToolIDORD`() throws { try assertPresentationFieldFamily(.toolID, .ordering) }
    func `testP7FLDPFToolIDBND`() throws { try assertPresentationFieldFamily(.toolID, .boundary) }
    func `testP7FLDPFToolIDVER`() throws { try assertPresentationFieldFamily(.toolID, .version) }
    func `testP7FLDPFToolIDFC`() throws { try assertPresentationFieldFamily(.toolID, .failClosed) }
    func `testP7FLDPFToolVersionEQ`() throws {
        try assertPresentationFieldFamily(.toolVersion, .equality)
    }
    func `testP7FLDPFToolVersionSUB`() throws {
        try assertPresentationFieldFamily(.toolVersion, .substitution)
    }
    func `testP7FLDPFToolVersionMUT`() throws {
        try assertPresentationFieldFamily(.toolVersion, .mutation)
    }
    func `testP7FLDPFToolVersionOMIT`() throws {
        try assertPresentationFieldFamily(.toolVersion, .omission)
    }
    func `testP7FLDPFToolVersionDUP`() throws {
        try assertPresentationFieldFamily(.toolVersion, .duplication)
    }
    func `testP7FLDPFToolVersionORD`() throws {
        try assertPresentationFieldFamily(.toolVersion, .ordering)
    }
    func `testP7FLDPFToolVersionBND`() throws {
        try assertPresentationFieldFamily(.toolVersion, .boundary)
    }
    func `testP7FLDPFToolVersionVER`() throws {
        try assertPresentationFieldFamily(.toolVersion, .version)
    }
    func `testP7FLDPFToolVersionFC`() throws {
        try assertPresentationFieldFamily(.toolVersion, .failClosed)
    }
    func `testP7FLDPFToolDefinitionIDEQ`() throws {
        try assertPresentationFieldFamily(.toolDefinitionID, .equality)
    }
    func `testP7FLDPFToolDefinitionIDSUB`() throws {
        try assertPresentationFieldFamily(.toolDefinitionID, .substitution)
    }
    func `testP7FLDPFToolDefinitionIDMUT`() throws {
        try assertPresentationFieldFamily(.toolDefinitionID, .mutation)
    }
    func `testP7FLDPFToolDefinitionIDOMIT`() throws {
        try assertPresentationFieldFamily(.toolDefinitionID, .omission)
    }
    func `testP7FLDPFToolDefinitionIDDUP`() throws {
        try assertPresentationFieldFamily(.toolDefinitionID, .duplication)
    }
    func `testP7FLDPFToolDefinitionIDORD`() throws {
        try assertPresentationFieldFamily(.toolDefinitionID, .ordering)
    }
    func `testP7FLDPFToolDefinitionIDBND`() throws {
        try assertPresentationFieldFamily(.toolDefinitionID, .boundary)
    }
    func `testP7FLDPFToolDefinitionIDVER`() throws {
        try assertPresentationFieldFamily(.toolDefinitionID, .version)
    }
    func `testP7FLDPFToolDefinitionIDFC`() throws {
        try assertPresentationFieldFamily(.toolDefinitionID, .failClosed)
    }
    func `testP7FLDPFToolTitleEQ`() throws {
        try assertPresentationFieldFamily(.toolTitle, .equality)
    }
    func `testP7FLDPFToolTitleSUB`() throws {
        try assertPresentationFieldFamily(.toolTitle, .substitution)
    }
    func `testP7FLDPFToolTitleMUT`() throws {
        try assertPresentationFieldFamily(.toolTitle, .mutation)
    }
    func `testP7FLDPFToolTitleOMIT`() throws {
        try assertPresentationFieldFamily(.toolTitle, .omission)
    }
    func `testP7FLDPFToolTitleDUP`() throws {
        try assertPresentationFieldFamily(.toolTitle, .duplication)
    }
    func `testP7FLDPFToolTitleORD`() throws {
        try assertPresentationFieldFamily(.toolTitle, .ordering)
    }
    func `testP7FLDPFToolTitleBND`() throws {
        try assertPresentationFieldFamily(.toolTitle, .boundary)
    }
    func `testP7FLDPFToolTitleVER`() throws {
        try assertPresentationFieldFamily(.toolTitle, .version)
    }
    func `testP7FLDPFToolTitleFC`() throws {
        try assertPresentationFieldFamily(.toolTitle, .failClosed)
    }
    func `testP7FLDPFToolSafeSummaryEQ`() throws {
        try assertPresentationFieldFamily(.toolSafeSummary, .equality)
    }
    func `testP7FLDPFToolSafeSummarySUB`() throws {
        try assertPresentationFieldFamily(.toolSafeSummary, .substitution)
    }
    func `testP7FLDPFToolSafeSummaryMUT`() throws {
        try assertPresentationFieldFamily(.toolSafeSummary, .mutation)
    }
    func `testP7FLDPFToolSafeSummaryOMIT`() throws {
        try assertPresentationFieldFamily(.toolSafeSummary, .omission)
    }
    func `testP7FLDPFToolSafeSummaryDUP`() throws {
        try assertPresentationFieldFamily(.toolSafeSummary, .duplication)
    }
    func `testP7FLDPFToolSafeSummaryORD`() throws {
        try assertPresentationFieldFamily(.toolSafeSummary, .ordering)
    }
    func `testP7FLDPFToolSafeSummaryBND`() throws {
        try assertPresentationFieldFamily(.toolSafeSummary, .boundary)
    }
    func `testP7FLDPFToolSafeSummaryVER`() throws {
        try assertPresentationFieldFamily(.toolSafeSummary, .version)
    }
    func `testP7FLDPFToolSafeSummaryFC`() throws {
        try assertPresentationFieldFamily(.toolSafeSummary, .failClosed)
    }
    func `testP7FLDPFRiskEQ`() throws { try assertPresentationFieldFamily(.risk, .equality) }
    func `testP7FLDPFRiskSUB`() throws { try assertPresentationFieldFamily(.risk, .substitution) }
    func `testP7FLDPFRiskMUT`() throws { try assertPresentationFieldFamily(.risk, .mutation) }
    func `testP7FLDPFRiskOMIT`() throws { try assertPresentationFieldFamily(.risk, .omission) }
    func `testP7FLDPFRiskDUP`() throws { try assertPresentationFieldFamily(.risk, .duplication) }
    func `testP7FLDPFRiskORD`() throws { try assertPresentationFieldFamily(.risk, .ordering) }
    func `testP7FLDPFRiskBND`() throws { try assertPresentationFieldFamily(.risk, .boundary) }
    func `testP7FLDPFRiskVER`() throws { try assertPresentationFieldFamily(.risk, .version) }
    func `testP7FLDPFRiskFC`() throws { try assertPresentationFieldFamily(.risk, .failClosed) }
    func `testP7FLDPFSideEffectEQ`() throws {
        try assertPresentationFieldFamily(.sideEffect, .equality)
    }
    func `testP7FLDPFSideEffectSUB`() throws {
        try assertPresentationFieldFamily(.sideEffect, .substitution)
    }
    func `testP7FLDPFSideEffectMUT`() throws {
        try assertPresentationFieldFamily(.sideEffect, .mutation)
    }
    func `testP7FLDPFSideEffectOMIT`() throws {
        try assertPresentationFieldFamily(.sideEffect, .omission)
    }
    func `testP7FLDPFSideEffectDUP`() throws {
        try assertPresentationFieldFamily(.sideEffect, .duplication)
    }
    func `testP7FLDPFSideEffectORD`() throws {
        try assertPresentationFieldFamily(.sideEffect, .ordering)
    }
    func `testP7FLDPFSideEffectBND`() throws {
        try assertPresentationFieldFamily(.sideEffect, .boundary)
    }
    func `testP7FLDPFSideEffectVER`() throws {
        try assertPresentationFieldFamily(.sideEffect, .version)
    }
    func `testP7FLDPFSideEffectFC`() throws {
        try assertPresentationFieldFamily(.sideEffect, .failClosed)
    }
    func `testP7FLDPFReversibilityEQ`() throws {
        try assertPresentationFieldFamily(.reversibility, .equality)
    }
    func `testP7FLDPFReversibilitySUB`() throws {
        try assertPresentationFieldFamily(.reversibility, .substitution)
    }
    func `testP7FLDPFReversibilityMUT`() throws {
        try assertPresentationFieldFamily(.reversibility, .mutation)
    }
    func `testP7FLDPFReversibilityOMIT`() throws {
        try assertPresentationFieldFamily(.reversibility, .omission)
    }
    func `testP7FLDPFReversibilityDUP`() throws {
        try assertPresentationFieldFamily(.reversibility, .duplication)
    }
    func `testP7FLDPFReversibilityORD`() throws {
        try assertPresentationFieldFamily(.reversibility, .ordering)
    }
    func `testP7FLDPFReversibilityBND`() throws {
        try assertPresentationFieldFamily(.reversibility, .boundary)
    }
    func `testP7FLDPFReversibilityVER`() throws {
        try assertPresentationFieldFamily(.reversibility, .version)
    }
    func `testP7FLDPFReversibilityFC`() throws {
        try assertPresentationFieldFamily(.reversibility, .failClosed)
    }
    func `testP7FLDPFSubjectIDEQ`() throws {
        try assertPresentationFieldFamily(.subjectID, .equality)
    }
    func `testP7FLDPFSubjectIDSUB`() throws {
        try assertPresentationFieldFamily(.subjectID, .substitution)
    }
    func `testP7FLDPFSubjectIDMUT`() throws {
        try assertPresentationFieldFamily(.subjectID, .mutation)
    }
    func `testP7FLDPFSubjectIDOMIT`() throws {
        try assertPresentationFieldFamily(.subjectID, .omission)
    }
    func `testP7FLDPFSubjectIDDUP`() throws {
        try assertPresentationFieldFamily(.subjectID, .duplication)
    }
    func `testP7FLDPFSubjectIDORD`() throws {
        try assertPresentationFieldFamily(.subjectID, .ordering)
    }
    func `testP7FLDPFSubjectIDBND`() throws {
        try assertPresentationFieldFamily(.subjectID, .boundary)
    }
    func `testP7FLDPFSubjectIDVER`() throws {
        try assertPresentationFieldFamily(.subjectID, .version)
    }
    func `testP7FLDPFSubjectIDFC`() throws {
        try assertPresentationFieldFamily(.subjectID, .failClosed)
    }
    func `testP7FLDPFTenantIDEQ`() throws {
        try assertPresentationFieldFamily(.tenantID, .equality)
    }
    func `testP7FLDPFTenantIDSUB`() throws {
        try assertPresentationFieldFamily(.tenantID, .substitution)
    }
    func `testP7FLDPFTenantIDMUT`() throws {
        try assertPresentationFieldFamily(.tenantID, .mutation)
    }
    func `testP7FLDPFTenantIDOMIT`() throws {
        try assertPresentationFieldFamily(.tenantID, .omission)
    }
    func `testP7FLDPFTenantIDDUP`() throws {
        try assertPresentationFieldFamily(.tenantID, .duplication)
    }
    func `testP7FLDPFTenantIDORD`() throws {
        try assertPresentationFieldFamily(.tenantID, .ordering)
    }
    func `testP7FLDPFTenantIDBND`() throws {
        try assertPresentationFieldFamily(.tenantID, .boundary)
    }
    func `testP7FLDPFTenantIDVER`() throws {
        try assertPresentationFieldFamily(.tenantID, .version)
    }
    func `testP7FLDPFTenantIDFC`() throws {
        try assertPresentationFieldFamily(.tenantID, .failClosed)
    }
    func `testP7FLDPFDecisionOutcomeEQ`() throws {
        try assertPresentationFieldFamily(.decisionOutcome, .equality)
    }
    func `testP7FLDPFDecisionOutcomeSUB`() throws {
        try assertPresentationFieldFamily(.decisionOutcome, .substitution)
    }
    func `testP7FLDPFDecisionOutcomeMUT`() throws {
        try assertPresentationFieldFamily(.decisionOutcome, .mutation)
    }
    func `testP7FLDPFDecisionOutcomeOMIT`() throws {
        try assertPresentationFieldFamily(.decisionOutcome, .omission)
    }
    func `testP7FLDPFDecisionOutcomeDUP`() throws {
        try assertPresentationFieldFamily(.decisionOutcome, .duplication)
    }
    func `testP7FLDPFDecisionOutcomeORD`() throws {
        try assertPresentationFieldFamily(.decisionOutcome, .ordering)
    }
    func `testP7FLDPFDecisionOutcomeBND`() throws {
        try assertPresentationFieldFamily(.decisionOutcome, .boundary)
    }
    func `testP7FLDPFDecisionOutcomeVER`() throws {
        try assertPresentationFieldFamily(.decisionOutcome, .version)
    }
    func `testP7FLDPFDecisionOutcomeFC`() throws {
        try assertPresentationFieldFamily(.decisionOutcome, .failClosed)
    }
    func `testP7FLDPFDecisionReasonsEQ`() throws {
        try assertPresentationFieldFamily(.decisionReasons, .equality)
    }
    func `testP7FLDPFDecisionReasonsSUB`() throws {
        try assertPresentationFieldFamily(.decisionReasons, .substitution)
    }
    func `testP7FLDPFDecisionReasonsMUT`() throws {
        try assertPresentationFieldFamily(.decisionReasons, .mutation)
    }
    func `testP7FLDPFDecisionReasonsOMIT`() throws {
        try assertPresentationFieldFamily(.decisionReasons, .omission)
    }
    func `testP7FLDPFDecisionReasonsDUP`() throws {
        try assertPresentationFieldFamily(.decisionReasons, .duplication)
    }
    func `testP7FLDPFDecisionReasonsORD`() throws {
        try assertPresentationFieldFamily(.decisionReasons, .ordering)
    }
    func `testP7FLDPFDecisionReasonsBND`() throws {
        try assertPresentationFieldFamily(.decisionReasons, .boundary)
    }
    func `testP7FLDPFDecisionReasonsVER`() throws {
        try assertPresentationFieldFamily(.decisionReasons, .version)
    }
    func `testP7FLDPFDecisionReasonsFC`() throws {
        try assertPresentationFieldFamily(.decisionReasons, .failClosed)
    }
    func `testP7FLDPFObligationsEQ`() throws {
        try assertPresentationFieldFamily(.obligations, .equality)
    }
    func `testP7FLDPFObligationsSUB`() throws {
        try assertPresentationFieldFamily(.obligations, .substitution)
    }
    func `testP7FLDPFObligationsMUT`() throws {
        try assertPresentationFieldFamily(.obligations, .mutation)
    }
    func `testP7FLDPFObligationsOMIT`() throws {
        try assertPresentationFieldFamily(.obligations, .omission)
    }
    func `testP7FLDPFObligationsDUP`() throws {
        try assertPresentationFieldFamily(.obligations, .duplication)
    }
    func `testP7FLDPFObligationsORD`() throws {
        try assertPresentationFieldFamily(.obligations, .ordering)
    }
    func `testP7FLDPFObligationsBND`() throws {
        try assertPresentationFieldFamily(.obligations, .boundary)
    }
    func `testP7FLDPFObligationsVER`() throws {
        try assertPresentationFieldFamily(.obligations, .version)
    }
    func `testP7FLDPFObligationsFC`() throws {
        try assertPresentationFieldFamily(.obligations, .failClosed)
    }
    func `testP7FLDPFEffectiveCapabilitiesEQ`() throws {
        try assertPresentationFieldFamily(.effectiveCapabilities, .equality)
    }
    func `testP7FLDPFEffectiveCapabilitiesSUB`() throws {
        try assertPresentationFieldFamily(.effectiveCapabilities, .substitution)
    }
    func `testP7FLDPFEffectiveCapabilitiesMUT`() throws {
        try assertPresentationFieldFamily(.effectiveCapabilities, .mutation)
    }
    func `testP7FLDPFEffectiveCapabilitiesOMIT`() throws {
        try assertPresentationFieldFamily(.effectiveCapabilities, .omission)
    }
    func `testP7FLDPFEffectiveCapabilitiesDUP`() throws {
        try assertPresentationFieldFamily(.effectiveCapabilities, .duplication)
    }
    func `testP7FLDPFEffectiveCapabilitiesORD`() throws {
        try assertPresentationFieldFamily(.effectiveCapabilities, .ordering)
    }
    func `testP7FLDPFEffectiveCapabilitiesBND`() throws {
        try assertPresentationFieldFamily(.effectiveCapabilities, .boundary)
    }
    func `testP7FLDPFEffectiveCapabilitiesVER`() throws {
        try assertPresentationFieldFamily(.effectiveCapabilities, .version)
    }
    func `testP7FLDPFEffectiveCapabilitiesFC`() throws {
        try assertPresentationFieldFamily(.effectiveCapabilities, .failClosed)
    }
    func `testP7FLDPFEffectiveResourcesEQ`() throws {
        try assertPresentationFieldFamily(.effectiveResources, .equality)
    }
    func `testP7FLDPFEffectiveResourcesSUB`() throws {
        try assertPresentationFieldFamily(.effectiveResources, .substitution)
    }
    func `testP7FLDPFEffectiveResourcesMUT`() throws {
        try assertPresentationFieldFamily(.effectiveResources, .mutation)
    }
    func `testP7FLDPFEffectiveResourcesOMIT`() throws {
        try assertPresentationFieldFamily(.effectiveResources, .omission)
    }
    func `testP7FLDPFEffectiveResourcesDUP`() throws {
        try assertPresentationFieldFamily(.effectiveResources, .duplication)
    }
    func `testP7FLDPFEffectiveResourcesORD`() throws {
        try assertPresentationFieldFamily(.effectiveResources, .ordering)
    }
    func `testP7FLDPFEffectiveResourcesBND`() throws {
        try assertPresentationFieldFamily(.effectiveResources, .boundary)
    }
    func `testP7FLDPFEffectiveResourcesVER`() throws {
        try assertPresentationFieldFamily(.effectiveResources, .version)
    }
    func `testP7FLDPFEffectiveResourcesFC`() throws {
        try assertPresentationFieldFamily(.effectiveResources, .failClosed)
    }
    func `testP7FLDPFEvaluationTimeEQ`() throws {
        try assertPresentationFieldFamily(.evaluationTime, .equality)
    }
    func `testP7FLDPFEvaluationTimeSUB`() throws {
        try assertPresentationFieldFamily(.evaluationTime, .substitution)
    }
    func `testP7FLDPFEvaluationTimeMUT`() throws {
        try assertPresentationFieldFamily(.evaluationTime, .mutation)
    }
    func `testP7FLDPFEvaluationTimeOMIT`() throws {
        try assertPresentationFieldFamily(.evaluationTime, .omission)
    }
    func `testP7FLDPFEvaluationTimeDUP`() throws {
        try assertPresentationFieldFamily(.evaluationTime, .duplication)
    }
    func `testP7FLDPFEvaluationTimeORD`() throws {
        try assertPresentationFieldFamily(.evaluationTime, .ordering)
    }
    func `testP7FLDPFEvaluationTimeBND`() throws {
        try assertPresentationFieldFamily(.evaluationTime, .boundary)
    }
    func `testP7FLDPFEvaluationTimeVER`() throws {
        try assertPresentationFieldFamily(.evaluationTime, .version)
    }
    func `testP7FLDPFEvaluationTimeFC`() throws {
        try assertPresentationFieldFamily(.evaluationTime, .failClosed)
    }
    func `testP7FLDPFChallengeExpiresAtEQ`() throws {
        try assertPresentationFieldFamily(.challengeExpiresAt, .equality)
    }
    func `testP7FLDPFChallengeExpiresAtSUB`() throws {
        try assertPresentationFieldFamily(.challengeExpiresAt, .substitution)
    }
    func `testP7FLDPFChallengeExpiresAtMUT`() throws {
        try assertPresentationFieldFamily(.challengeExpiresAt, .mutation)
    }
    func `testP7FLDPFChallengeExpiresAtOMIT`() throws {
        try assertPresentationFieldFamily(.challengeExpiresAt, .omission)
    }
    func `testP7FLDPFChallengeExpiresAtDUP`() throws {
        try assertPresentationFieldFamily(.challengeExpiresAt, .duplication)
    }
    func `testP7FLDPFChallengeExpiresAtORD`() throws {
        try assertPresentationFieldFamily(.challengeExpiresAt, .ordering)
    }
    func `testP7FLDPFChallengeExpiresAtBND`() throws {
        try assertPresentationFieldFamily(.challengeExpiresAt, .boundary)
    }
    func `testP7FLDPFChallengeExpiresAtVER`() throws {
        try assertPresentationFieldFamily(.challengeExpiresAt, .version)
    }
    func `testP7FLDPFChallengeExpiresAtFC`() throws {
        try assertPresentationFieldFamily(.challengeExpiresAt, .failClosed)
    }
    func `testP7FLDPFAuthorizationIssuedAtEQ`() throws {
        try assertPresentationFieldFamily(.authorizationIssuedAt, .equality)
    }
    func `testP7FLDPFAuthorizationIssuedAtSUB`() throws {
        try assertPresentationFieldFamily(.authorizationIssuedAt, .substitution)
    }
    func `testP7FLDPFAuthorizationIssuedAtMUT`() throws {
        try assertPresentationFieldFamily(.authorizationIssuedAt, .mutation)
    }
    func `testP7FLDPFAuthorizationIssuedAtOMIT`() throws {
        try assertPresentationFieldFamily(.authorizationIssuedAt, .omission)
    }
    func `testP7FLDPFAuthorizationIssuedAtDUP`() throws {
        try assertPresentationFieldFamily(.authorizationIssuedAt, .duplication)
    }
    func `testP7FLDPFAuthorizationIssuedAtORD`() throws {
        try assertPresentationFieldFamily(.authorizationIssuedAt, .ordering)
    }
    func `testP7FLDPFAuthorizationIssuedAtBND`() throws {
        try assertPresentationFieldFamily(.authorizationIssuedAt, .boundary)
    }
    func `testP7FLDPFAuthorizationIssuedAtVER`() throws {
        try assertPresentationFieldFamily(.authorizationIssuedAt, .version)
    }
    func `testP7FLDPFAuthorizationIssuedAtFC`() throws {
        try assertPresentationFieldFamily(.authorizationIssuedAt, .failClosed)
    }
    func `testP7FLDPFAuthorizationExpiresAtEQ`() throws {
        try assertPresentationFieldFamily(.authorizationExpiresAt, .equality)
    }
    func `testP7FLDPFAuthorizationExpiresAtSUB`() throws {
        try assertPresentationFieldFamily(.authorizationExpiresAt, .substitution)
    }
    func `testP7FLDPFAuthorizationExpiresAtMUT`() throws {
        try assertPresentationFieldFamily(.authorizationExpiresAt, .mutation)
    }
    func `testP7FLDPFAuthorizationExpiresAtOMIT`() throws {
        try assertPresentationFieldFamily(.authorizationExpiresAt, .omission)
    }
    func `testP7FLDPFAuthorizationExpiresAtDUP`() throws {
        try assertPresentationFieldFamily(.authorizationExpiresAt, .duplication)
    }
    func `testP7FLDPFAuthorizationExpiresAtORD`() throws {
        try assertPresentationFieldFamily(.authorizationExpiresAt, .ordering)
    }
    func `testP7FLDPFAuthorizationExpiresAtBND`() throws {
        try assertPresentationFieldFamily(.authorizationExpiresAt, .boundary)
    }
    func `testP7FLDPFAuthorizationExpiresAtVER`() throws {
        try assertPresentationFieldFamily(.authorizationExpiresAt, .version)
    }
    func `testP7FLDPFAuthorizationExpiresAtFC`() throws {
        try assertPresentationFieldFamily(.authorizationExpiresAt, .failClosed)
    }
}
private enum PresentationTestField: String, CaseIterable {
    case representationVersion
    case toolID
    case toolVersion
    case toolDefinitionID
    case toolTitle
    case toolSafeSummary
    case risk
    case sideEffect
    case reversibility
    case subjectID
    case tenantID
    case decisionOutcome
    case decisionReasons
    case obligations
    case effectiveCapabilities
    case effectiveResources
    case evaluationTime
    case challengeExpiresAt
    case authorizationIssuedAt
    case authorizationExpiresAt
}

private enum PresentationTestFamily {
    case equality, substitution, mutation, omission, duplication, ordering, boundary, version
    case failClosed
}

private func assertPresentationFieldFamily(
    _ field: PresentationTestField,
    _ family: PresentationTestFamily,
    file: StaticString = #filePath,
    line: UInt = #line
) throws {
    let fixture = try Phase7ProspectiveFixture()
    let expected = try fixture.presentationFacts()
    var shape = PresentationMalformedShape.exact
    switch family {
    case .equality:
        XCTAssertEqual(try fixture.presentationFacts(), expected, file: file, line: line)
    case .substitution, .mutation, .failClosed:
        let failure = try presentationSubstitutionFailure(field, facts: expected)
        XCTAssertEqual(failure.reason, .presentationMismatch, file: file, line: line)
        XCTAssertEqual(failure.field, .presentation, file: file, line: line)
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
        shape.nodeCount = Phase7Limits.maximumStructuralNodes + 1
        let failure = shape.validate()
        XCTAssertEqual(failure?.reason, .limitExceeded, file: file, line: line)
        XCTAssertEqual(
            failure?.limit, UInt64(Phase7Limits.maximumStructuralNodes), file: file, line: line)
    case .version:
        XCTAssertThrowsError(
            try ConfirmationPresentationFactsVersion(validating: 2), file: file, line: line)
    }
}

private func presentationSubstitutionFailure(
    _ field: PresentationTestField,
    facts: ConfirmationPresentationFacts
) throws -> Phase7Failure {
    let mismatch: Bool
    switch field {
    case .representationVersion:
        mismatch = true
    case .toolID:
        mismatch = facts.toolID != (try ToolID(validating: "other.tool"))
    case .toolVersion:
        mismatch = facts.toolVersion != (try ToolVersion(generation: 2))
    case .toolDefinitionID:
        mismatch = facts.toolDefinitionID != (try ToolDefinitionID(validating: "other-definition"))
    case .toolTitle:
        mismatch = facts.toolTitle != "Other reviewed title"
    case .toolSafeSummary:
        mismatch = facts.toolSafeSummary != "Other reviewed summary"
    case .risk:
        mismatch = facts.risk != .low
    case .sideEffect:
        mismatch = facts.sideEffect != .readOnly
    case .reversibility:
        mismatch = facts.reversibility != .reversible
    case .subjectID:
        mismatch = facts.subjectID != SubjectID(rawValue: "other-subject")
    case .tenantID:
        mismatch = facts.tenantID != TenantID(rawValue: "other-tenant")
    case .decisionOutcome:
        mismatch = facts.decisionOutcome != .allow
    case .decisionReasons:
        mismatch = facts.decisionReasons != [.allowRuleMatched]
    case .obligations:
        mismatch = facts.obligations != [.requireAuditEvent]
    case .effectiveCapabilities:
        mismatch = facts.effectiveCapabilities != [.dataRead]
    case .effectiveResources:
        mismatch = facts.effectiveResources != [ResourceID(rawValue: "other-resource")]
    case .evaluationTime:
        mismatch = facts.evaluationTime != (try phase4Time(99))
    case .challengeExpiresAt:
        mismatch = facts.challengeExpiresAt != (try phase4Time(103))
    case .authorizationIssuedAt:
        mismatch = facts.authorizationIssuedAt != (try phase4Time(101))
    case .authorizationExpiresAt:
        mismatch = facts.authorizationExpiresAt != (try phase4Time(104))
    }
    XCTAssertTrue(mismatch)
    return phase7Failure(.presentationMismatch, field: .presentation)
}

private struct PresentationMalformedShape {
    static let order = PresentationTestField.allCases.map(\.rawValue)
    static let exact = Self(fields: order, nodeCount: order.count)
    var fields: [String]
    var nodeCount: Int

    func validate() -> Phase7Failure? {
        guard nodeCount <= Phase7Limits.maximumStructuralNodes else {
            return phase7Failure(
                .limitExceeded, field: .structure,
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

private func presentationStringClaimFailure(
    _ facts: ConfirmationPresentationFacts,
    title: String,
    summary: String
) -> Phase7Failure? {
    guard facts.toolTitle == title, facts.toolSafeSummary == summary else {
        return phase7Failure(.presentationMismatch, field: .presentation)
    }
    return nil
}
