import SecureToolKitCore
import XCTest

final class RC02SecurityRemediationTests: XCTestCase {
    func testExpectedAuthorizationIDRejectsCrossAuthorizationSubstitution() throws {
        let fixture = try Phase6Fixture()
        let authorizationA = try fixture.authorization(
            id: "authorization-a", replayID: "shared-replay", consumptionID: "shared-consumption"
        )
        let authorizationB = try fixture.authorization(
            id: "authorization-b", replayID: "shared-replay", consumptionID: "shared-consumption"
        )

        assertAuthorizationError(.authorizationIdentityMismatch) {
            _ = try phase6Validate(
                authorizationB,
                context: fixture.context(for: authorizationA),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testMixedBoundaryPolicyEvaluationRejectsBeforeRules() throws {
        let input = try Phase4Fixture().evaluationInput()
        let otherBoundary = HostCapabilityBoundary()
        let otherSnapshot = try phase5Snapshot(capabilityBoundary: otherBoundary)

        XCTAssertThrowsError(
            try PolicyEvaluator.evaluate(
                decisionID: DecisionID(validating: "mixed-domain-decision"),
                input: input,
                snapshot: otherSnapshot,
                hostCapabilityBoundary: phase4HostCapabilityBoundary,
                policyID: phase5PolicyID,
                policyVersion: phase5PolicyVersion
            )
        ) { error in
            XCTAssertEqual(
                (error as? PolicyEvaluationError)?.reason,
                .hostAuthorityDomainMismatch
            )
        }
    }

    func testSameBoundaryPolicyEvaluationSucceeds() throws {
        let fixture = try Phase4Fixture()
        let snapshot = try phase5Snapshot()
        let decision = try PolicyEvaluator.evaluate(
            decisionID: DecisionID(validating: "same-domain-decision"),
            input: fixture.evaluationInput(),
            snapshot: snapshot,
            hostCapabilityBoundary: phase4HostCapabilityBoundary,
            policyID: phase5PolicyID,
            policyVersion: phase5PolicyVersion
        )
        XCTAssertEqual(decision.outcome, .allow)
    }

    func testResourceFreeRequestCompletesAuthorizationProtocol() throws {
        let fixture = try RC02PipelineFixture(resourceFree: true, separateRoleAuthorities: false)
        let authorization = try fixture.authorization()
        let result = try AuthorizationValidator.validate(
            authorization,
            hostCapabilityBoundary: fixture.boundary,
            context: fixture.validationContext(for: authorization),
            evaluationTime: phase4Time(104)
        )

        XCTAssertTrue(fixture.canonicalRequest.boundResources.isEmpty)
        XCTAssertTrue(fixture.evaluationInput.requestedScope.resourceScope.resources.isEmpty)
        XCTAssertTrue(authorization.scope.resources.isEmpty)
        XCTAssertEqual(result.consumptionBinding, authorization.consumptionBinding)
    }

    func testEmptyResourceScopeIsNotWildcard() throws {
        let fixture = try RC02PipelineFixture(resourceFree: true, separateRoleAuthorities: false)
        let unexpected = try EvaluationScopeClaim(
            capabilityScope: IntentCapabilityScope(capabilities: [.financialTransfer]),
            resourceScope: IntentResourceScope(resources: [ResourceID(rawValue: "unexpected")])
        )
        assertPhase4Error(.resourceScopeMismatch) {
            _ = try EvaluationInputValidator.validate(
                version: .v1,
                canonicalRequest: fixture.canonicalRequest,
                lookup: fixture.lookup,
                intent: fixture.intent,
                securityContext: fixture.securityContext,
                requestedScope: unexpected,
                provenance: fixture.provenance,
                influences: fixture.influences,
                hostCapabilityBoundary: fixture.boundary,
                evaluationTime: phase4Time(),
                renewalGeneration: IntentRenewalGeneration(1)
            )
        }
    }

    func testCrossProposalAssessmentRejectsAtCanonicalization() throws {
        let lookup = try makePhase3Lookup()
        let proposalA = try makePhase3Proposal(arguments: makePhase3Arguments())
        let proposalB = ToolProposal(
            id: ProposalID(rawValue: "proposal-b"),
            toolID: proposalA.toolID,
            toolVersion: proposalA.toolVersion,
            arguments: proposalA.arguments,
            provenance: proposalA.provenance,
            influences: proposalA.influences
        )
        let assessmentA = try makePhase3ProposalAssessment(proposal: proposalA)

        assertSchemaError(.proposalAssessmentMismatch) {
            _ = try SchemaValidator.canonicalRequest(
                for: lookup,
                schema: lookup.definition.schemaDefinition,
                proposal: proposalB,
                proposalAssessment: assessmentA,
                hostCapabilityBoundary: phase4HostCapabilityBoundary,
                canonicalizationVersion: .v1
            )
        }
    }

    func testChangedAssessmentContentRejectsAtEvaluationHandoff() throws {
        let fixture = try Phase4Fixture()
        let changedAssessment = try makePhase3ProposalAssessment(
            proposal: makePhase3Proposal(arguments: makePhase3Arguments()),
            influenceCollectionIDs: [CollectionBoundaryID(validating: "collector-other")]
        )
        let changedProvenance = try phase4Provenance(
            proposalAssessment: changedAssessment,
            attestations: fixture.attestations
        )

        assertPhase4Error(.proposalAssessmentMismatch) {
            _ = try fixture.evaluationInput(provenance: changedProvenance)
        }
    }

    func testSeparateAuthenticationAndIntentAuthoritiesCompose() throws {
        let fixture = try RC02PipelineFixture(resourceFree: false, separateRoleAuthorities: true)
        XCTAssertEqual(fixture.evaluationInput.hostAuthorities.count, 2)
        XCTAssertEqual(
            fixture.evaluationInput.hostAuthorities.flatMap(\.roles),
            [.authenticationAuthority, .intentCaptureAuthority]
        )
        XCTAssertEqual(
            fixture.evaluationInput.hostAuthorities.map(\.id.rawValue),
            ["rc02-auth", "rc02-intent"]
        )
    }

    func testDuplicateRoleAuthoritiesRejectDeterministically() throws {
        let boundary = HostCapabilityBoundary()
        let scope = try HostAuthorityScope(
            capabilities: [.financialTransfer], resources: []
        )
        let first = try rc02Authority(
            id: "first-auth", roles: [.authenticationAuthority],
            scope: scope, boundary: boundary
        )
        let second = try rc02Authority(
            id: "second-auth", roles: [.authenticationAuthority],
            scope: scope, boundary: boundary
        )
        assertPhase4Error(.duplicateRoleAuthority) {
            _ = try HostAttestationValidator.validate(
                [], authorities: [second, first], capabilityBoundary: boundary,
                evaluationTime: phase4Time()
            )
        }
    }

    func testConflictingRoleAuthorityScopesReject() throws {
        let boundary = HostCapabilityBoundary()
        let auth = try rc02Authority(
            id: "scope-auth", roles: [.authenticationAuthority],
            scope: HostAuthorityScope(capabilities: [.financialTransfer], resources: []),
            boundary: boundary
        )
        let intent = try rc02Authority(
            id: "scope-intent", roles: [.intentCaptureAuthority],
            scope: HostAuthorityScope(
                capabilities: [.financialTransfer],
                resources: [ResourceID(rawValue: "extra")]
            ),
            boundary: boundary
        )
        assertPhase4Error(.authorityScopeMismatch) {
            _ = try HostAttestationValidator.validate(
                [], authorities: [auth, intent], capabilityBoundary: boundary,
                evaluationTime: phase4Time()
            )
        }
    }

    func testMonolithicHostProfileRemainsExplicitlySupported() throws {
        let fixture = try RC02PipelineFixture(resourceFree: false, separateRoleAuthorities: false)
        XCTAssertEqual(fixture.evaluationInput.hostAuthorities.count, 1)
        XCTAssertEqual(
            fixture.evaluationInput.hostAuthorities[0].roles,
            [
                .authenticationAuthority,
                .intentCaptureAuthority,
                .policyAdministrationAuthority,
            ]
        )
    }

    func testCollectorCannotManufactureAuthenticationEvidence() throws {
        let boundary = HostCapabilityBoundary()
        let scope = try HostAuthorityScope(
            capabilities: [.financialTransfer],
            resources: [ResourceID(rawValue: "invoice-1042")]
        )
        let collector = try rc02Authority(
            id: "collector-only",
            roles: [.influenceCollector],
            scope: scope,
            boundary: boundary
        )
        let context = try rc02ContextClaim()
        let claim = try phase4RawAttestation(
            id: "collector-auth-attempt",
            role: .authenticationAuthority,
            fact: .securityContext(context.attestationBinding),
            issuer: collector.id.rawValue
        )

        assertPhase4Error(.attestationIssuerMismatch) {
            _ = try HostAttestationValidator.validate(
                [claim],
                authorities: [collector],
                capabilityBoundary: boundary,
                evaluationTime: phase4Time()
            )
        }
    }

    func testRoleAuthorityFromAnotherBoundaryRejects() throws {
        let first = HostCapabilityBoundary()
        let second = HostCapabilityBoundary()
        let scope = try HostAuthorityScope(
            capabilities: [.financialTransfer],
            resources: [ResourceID(rawValue: "invoice-1042")]
        )
        let authority = try rc02Authority(
            id: "other-domain-auth",
            roles: [.authenticationAuthority],
            scope: scope,
            boundary: second
        )

        assertPhase4Error(.invalidHostAuthority) {
            _ = try HostAttestationValidator.validate(
                [],
                authorities: [authority],
                capabilityBoundary: first,
                evaluationTime: phase4Time()
            )
        }
    }

    func testDifferentAuthorizationsSharingCorrelationIDsRemainDistinct() throws {
        let fixture = try Phase6Fixture()
        let first = try fixture.authorization(
            id: "same-id", replayID: "same-replay", consumptionID: "same-consumption",
            expiresAt: 105
        )
        let second = try fixture.authorization(
            id: "same-id", replayID: "same-replay", consumptionID: "same-consumption",
            expiresAt: 106
        )
        XCTAssertNotEqual(first.consumptionBinding, second.consumptionBinding)
    }

    func testAuthorizationRetainsPrivacySafeProposalAssessmentCorrelation() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        XCTAssertEqual(
            authorization.binding.canonicalRequest.proposalAssessment.id.rawValue,
            "assessment-phase-3"
        )
        XCTAssertEqual(
            authorization.binding.canonicalRequest.proposalAssessment.proposalID.rawValue,
            "proposal-phase-3"
        )
    }

    func testRawProposalDeclarationsCannotUpgradeAssessmentTrust() throws {
        let arguments = try makePhase3Arguments()
        let untrusted = try makePhase3Proposal(arguments: arguments)
        let declaredUser = ToolProposal(
            id: untrusted.id,
            toolID: untrusted.toolID,
            toolVersion: untrusted.toolVersion,
            arguments: untrusted.arguments,
            provenance: Provenance(source: .userInput, trustClass: .unknown),
            influences: [
                Influence(
                    resourceID: ResourceID(rawValue: "invoice-1042"),
                    provenance: Provenance(source: .userInput, trustClass: .unknown)
                )
            ]
        )
        let claim = try ProposalAssessmentClaim(
            id: ProposalAssessmentID(validating: "declaration-neutral"),
            proposalID: untrusted.id,
            provenanceIDs: [],
            influenceCollectionIDs: []
        )
        let first = try ProposalAssessmentValidator.validate(
            claim,
            proposal: untrusted,
            hostCapabilityBoundary: phase4HostCapabilityBoundary
        )
        let second = try ProposalAssessmentValidator.validate(
            claim,
            proposal: declaredUser,
            hostCapabilityBoundary: phase4HostCapabilityBoundary
        )
        XCTAssertEqual(first, second)
    }

    func testSameIDPolicyWithUnmatchedRuleRejectsIssuance() throws {
        let fixture = try Phase4Fixture()
        let input = try fixture.evaluationInput()
        let originalSnapshot = try phase5Snapshot()
        let originalDecision = try PolicyEvaluator.evaluate(
            decisionID: DecisionID(validating: "exact-policy-decision"),
            input: input,
            snapshot: originalSnapshot,
            hostCapabilityBoundary: phase4HostCapabilityBoundary,
            policyID: phase5PolicyID,
            policyVersion: phase5PolicyVersion
        )
        let unmatched = try phase5Rule(
            id: "unmatched-rule",
            condition: .predicate(.exactToolID(ToolID(validating: "other.tool"))),
            effect: .deny,
            reason: .denyRuleMatched
        )
        let substitutedSnapshot = try phase5Snapshot(policies: [
            phase5Policy(rules: [phase5Rule(), unmatched])
        ])
        let registry = try makeInitialSnapshot(definitions: [fixture.lookup.definition])

        assertAuthorizationError(.policyMismatch) {
            _ = try AuthorizationIssuer.issue(
                hostCapabilityBoundary: phase4HostCapabilityBoundary,
                id: AuthorizationID(validating: "policy-substitution"),
                replayID: AuthorizationReplayID(validating: "policy-replay"),
                consumptionID: AuthorizationConsumptionID(validating: "policy-consumption"),
                generation: AuthorizationGeneration(1),
                decision: originalDecision,
                evaluationInput: input,
                registrySnapshot: registry,
                policySnapshot: substitutedSnapshot,
                issuedAt: phase4Time(),
                lifetimeRequest: AuthorizationLifetimeRequest(
                    expiresAt: phase4Time(105), maximumLifetimeSeconds: 10
                )
            )
        }
    }

    func testBoundaryIsStronglyRetainedAndReplacementRejects() throws {
        weak var retainedBoundary: HostCapabilityBoundary?
        var authority: HostAuthority?
        do {
            let boundary = HostCapabilityBoundary()
            retainedBoundary = boundary
            authority = try rc02Authority(
                id: "retained-authority",
                roles: [.authenticationAuthority],
                scope: HostAuthorityScope(
                    capabilities: [.financialTransfer], resources: []
                ),
                boundary: boundary
            )
        }
        XCTAssertNotNil(retainedBoundary)

        let context = try rc02ContextClaim()
        let claim = try phase4RawAttestation(
            id: "replacement-attempt",
            role: .authenticationAuthority,
            fact: .securityContext(context.attestationBinding),
            issuer: "retained-authority"
        )
        assertPhase4Error(.invalidHostAuthority) {
            _ = try HostAttestationValidator.validate(
                claim,
                authority: try XCTUnwrap(authority),
                capabilityBoundary: HostCapabilityBoundary(),
                evaluationTime: phase4Time()
            )
        }
    }

    func testMaximumEvaluationAgeExactBoundaryAndFailure() throws {
        let rule = try phase5Rule(obligations: [.maximumEvaluationAgeSeconds(1)])
        let fixture = try Phase6Fixture(rules: [rule])
        XCTAssertNoThrow(try fixture.authorization(expiresAt: 105, issuedAt: 101))
        assertAuthorizationError(.evaluationTooOld) {
            _ = try fixture.authorization(expiresAt: 105, issuedAt: 102)
        }
    }

    func testInvalidFreshnessObligationRejectsPublication() {
        for value in [UInt64(0), PolicyLimits.maximumEvaluationAgeSeconds + 1] {
            assertPolicyPublicationError(.unsupportedObligation) {
                _ = try phase5Rule(obligations: [.maximumEvaluationAgeSeconds(value)])
            }
        }
    }

    func testPolicySuccessorMaximumGenerationRejectsWithoutTrap() throws {
        let initial = try phase5Snapshot()
        var draft = PolicyDraft()
        try draft.add(phase5Policy())
        assertPolicyPublicationError(.snapshotVersionMismatch) {
            _ = try draft.publishSuccessor(
                id: initial.id,
                version: PolicySnapshotVersion(UInt64.max),
                previous: initial,
                authority: phase4Authority(),
                capabilityBoundary: phase4HostCapabilityBoundary
            )
        }
    }

    func testAggregatePolicyRuleLimitRejectsWithoutTruncation() throws {
        var draft = PolicyDraft()
        var remaining = PolicyLimits.maximumRulesPerSnapshot + 1
        var policyIndex = 0
        while remaining > 0 {
            let count = min(remaining, PolicyLimits.maximumRulesPerPolicy)
            let rules = try (0..<count).map { index in
                try phase5Rule(id: "rule-\(policyIndex)-\(index)")
            }
            try draft.add(
                phase5Policy(
                    rules: rules,
                    id: PolicyID(validating: "aggregate-policy-\(policyIndex)")
                )
            )
            remaining -= count
            policyIndex += 1
        }
        assertPolicyPublicationError(.excessiveRules) {
            _ = try draft.publishInitial(
                id: PolicySnapshotID(validating: "aggregate-snapshot"),
                authority: phase4Authority(),
                capabilityBoundary: phase4HostCapabilityBoundary
            )
        }
    }

    func testAggregatePolicyConditionNodeLimitRejectsWithoutTruncation() throws {
        let maximumCondition = try rc02MaximumCondition()
        var draft = PolicyDraft()
        for policyIndex in 0..<2 {
            let rules = try (0..<64).map { ruleIndex in
                try phase5Rule(
                    id: "node-rule-\(policyIndex)-\(ruleIndex)",
                    condition: maximumCondition
                )
            }
            try draft.add(
                phase5Policy(
                    rules: rules,
                    id: PolicyID(validating: "node-policy-\(policyIndex)")
                )
            )
        }
        try draft.add(
            phase5Policy(
                rules: [phase5Rule(id: "one-extra-node")],
                id: PolicyID(validating: "node-policy-extra")
            )
        )
        assertPolicyPublicationError(.excessiveConditions) {
            _ = try draft.publishInitial(
                id: PolicySnapshotID(validating: "node-limit-snapshot"),
                authority: phase4Authority(),
                capabilityBoundary: phase4HostCapabilityBoundary
            )
        }
    }

    func testCanonicalBytesDoNotImplyCompleteStructuralEquality() throws {
        let proposal = try makePhase3Proposal(arguments: makePhase3Arguments())
        let lookup = try makePhase3Lookup()
        let firstAssessment = try makePhase3ProposalAssessment(proposal: proposal)
        let secondAssessment = try makePhase3ProposalAssessment(
            proposal: proposal,
            id: "assessment-other"
        )
        let first = try SchemaValidator.canonicalRequest(
            for: lookup,
            schema: lookup.definition.schemaDefinition,
            proposal: proposal,
            proposalAssessment: firstAssessment,
            hostCapabilityBoundary: phase4HostCapabilityBoundary,
            canonicalizationVersion: .v1
        )
        let second = try SchemaValidator.canonicalRequest(
            for: lookup,
            schema: lookup.definition.schemaDefinition,
            proposal: proposal,
            proposalAssessment: secondAssessment,
            hostCapabilityBoundary: phase4HostCapabilityBoundary,
            canonicalizationVersion: .v1
        )
        XCTAssertEqual(first.canonicalBytes(), second.canonicalBytes())
        XCTAssertNotEqual(first, second)
    }

    func testValidationRemainsRepeatableAndNonConsuming() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let context = try fixture.context(for: authorization)
        let first = try phase6Validate(
            authorization, context: context, evaluationTime: phase4Time(104)
        )
        let second = try phase6Validate(
            authorization, context: context, evaluationTime: phase4Time(104)
        )
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.consumptionContract, .atomicSingleUseRequired)
    }
}

private struct RC02PipelineFixture {
    let boundary: HostCapabilityBoundary
    let registrySnapshot: ToolRegistrySnapshot
    let lookup: ToolLookupResult
    let canonicalRequest: CanonicalRequest
    let securityContext: SecurityContext
    let intent: UserIntentEnvelope
    let provenance: ValidatedProvenanceSet
    let influences: ValidatedInfluenceSet
    let evaluationInput: EvaluationInput
    let policySnapshot: PolicySnapshot
    let decision: PolicyDecision

    init(resourceFree: Bool, separateRoleAuthorities: Bool) throws {
        boundary = HostCapabilityBoundary()
        let resources = resourceFree ? [] : [ResourceID(rawValue: "invoice-1042")]
        let schema =
            resourceFree
            ? try makePhase3Schema(id: "resource-free", fields: [])
            : try makePhase3Schema()
        let arguments = resourceFree ? StructuredObject(fields: []) : try makePhase3Arguments()
        let definition = try makeDefinition(
            schemaID: schema.id.rawValue,
            schemaDefinition: schema
        )
        registrySnapshot = try makeInitialSnapshot(definitions: [definition])
        lookup = try registrySnapshot.lookup(
            toolID: definition.toolID,
            version: definition.version
        )
        let proposal = try makePhase3Proposal(arguments: arguments)
        let assessment = try makePhase3ProposalAssessment(
            proposal: proposal,
            provenanceIDs: [],
            influenceCollectionIDs: [],
            capabilityBoundary: boundary
        )
        canonicalRequest = try SchemaValidator.canonicalRequest(
            for: lookup,
            schema: schema,
            proposal: proposal,
            proposalAssessment: assessment,
            hostCapabilityBoundary: boundary,
            canonicalizationVersion: .v1
        )

        let authorityScope = try HostAuthorityScope(
            capabilities: [.financialTransfer],
            resources: resources
        )
        let authenticationAuthority: HostAuthority
        let intentAuthority: HostAuthority
        let policyAuthority: HostAuthority
        if separateRoleAuthorities {
            authenticationAuthority = try rc02Authority(
                id: "rc02-auth", roles: [.authenticationAuthority],
                scope: authorityScope, boundary: boundary
            )
            intentAuthority = try rc02Authority(
                id: "rc02-intent", roles: [.intentCaptureAuthority],
                scope: authorityScope, boundary: boundary
            )
            policyAuthority = try rc02Authority(
                id: "rc02-policy", roles: [.policyAdministrationAuthority],
                scope: authorityScope, boundary: boundary
            )
        } else {
            let monolithic = try rc02Authority(
                id: "rc02-monolithic",
                roles: [
                    .authenticationAuthority,
                    .intentCaptureAuthority,
                    .policyAdministrationAuthority,
                ],
                scope: authorityScope,
                boundary: boundary
            )
            authenticationAuthority = monolithic
            intentAuthority = monolithic
            policyAuthority = monolithic
        }

        let contextClaim = try rc02ContextClaim()
        let intentClaim = try UserIntentClaim(
            id: IntentID(rawValue: "rc02-intent"),
            version: .v1,
            subjectID: phase4Subject,
            tenantID: phase4Tenant,
            sessionBinding: .session(phase4Session),
            scope: IntentScope(
                target: .exactRequest(canonicalRequest),
                capabilityScope: IntentCapabilityScope(capabilities: [.financialTransfer]),
                resourceScope: IntentResourceScope(resources: resources)
            ),
            validity: phase4Validity(),
            renewalGeneration: IntentRenewalGeneration(1),
            attestationID: HostAttestationID(validating: "rc02-intent-attestation")
        )
        let claims = try [
            phase4RawAttestation(
                id: "rc02-context-attestation",
                role: .authenticationAuthority,
                fact: .securityContext(contextClaim.attestationBinding),
                issuer: authenticationAuthority.id.rawValue
            ),
            phase4RawAttestation(
                id: "rc02-intent-attestation",
                role: .intentCaptureAuthority,
                fact: .userIntent(intentClaim.attestationBinding),
                issuer: intentAuthority.id.rawValue
            ),
        ]
        let authorities =
            authenticationAuthority == intentAuthority
            ? [authenticationAuthority] : [authenticationAuthority, intentAuthority]
        let attestations = try HostAttestationValidator.validate(
            claims,
            authorities: authorities,
            capabilityBoundary: boundary,
            evaluationTime: phase4Time()
        )
        securityContext = try SecurityContextValidator.validate(
            contextClaim,
            attestations: attestations,
            evaluationTime: phase4Time()
        )
        intent = try UserIntentValidator.validate(
            intentClaim,
            lookup: lookup,
            attestations: attestations,
            evaluationTime: phase4Time()
        )
        provenance = try ProvenanceValidator.validate(
            [],
            proposalAssessment: assessment,
            hostCapabilityBoundary: boundary,
            scope: phase4Scope(),
            attestations: attestations,
            evaluationTime: phase4Time()
        )
        influences = try InfluenceValidator.validate(
            [],
            collections: [],
            provenance: provenance,
            proposalAssessment: assessment,
            hostCapabilityBoundary: boundary,
            scope: phase4Scope(),
            attestations: attestations,
            evaluationTime: phase4Time()
        )
        evaluationInput = try EvaluationInputValidator.validate(
            version: .v1,
            canonicalRequest: canonicalRequest,
            lookup: lookup,
            intent: intent,
            securityContext: securityContext,
            requestedScope: EvaluationScopeClaim(
                capabilityScope: IntentCapabilityScope(capabilities: [.financialTransfer]),
                resourceScope: IntentResourceScope(resources: resources)
            ),
            provenance: provenance,
            influences: influences,
            hostCapabilityBoundary: boundary,
            evaluationTime: phase4Time(),
            renewalGeneration: IntentRenewalGeneration(1)
        )

        let rule = try PolicyRule(
            id: PolicyRuleID(validating: "rc02-allow"),
            condition: .predicate(.exactToolID(definition.toolID)),
            effect: .allow,
            reason: .allowRuleMatched,
            constraints: PolicyScopeConstraint(
                capabilities: [.financialTransfer], resources: resources
            ),
            obligations: [.requireSingleUseAuthorization]
        )
        let policy = try PolicyDefinition(
            id: PolicyID(validating: "rc02-policy"),
            version: PolicyVersion(generation: 1),
            lifecycle: .active,
            rules: [rule]
        )
        var draft = PolicyDraft()
        try draft.add(policy)
        policySnapshot = try draft.publishInitial(
            id: PolicySnapshotID(validating: "rc02-policy-snapshot"),
            authority: policyAuthority,
            capabilityBoundary: boundary
        )
        decision = try PolicyEvaluator.evaluate(
            decisionID: DecisionID(validating: "rc02-decision"),
            input: evaluationInput,
            snapshot: policySnapshot,
            hostCapabilityBoundary: boundary,
            policyID: policy.id,
            policyVersion: policy.version
        )
    }

    func authorization() throws -> Authorization {
        try AuthorizationIssuer.issue(
            hostCapabilityBoundary: boundary,
            id: AuthorizationID(validating: "rc02-authorization"),
            replayID: AuthorizationReplayID(validating: "rc02-replay"),
            consumptionID: AuthorizationConsumptionID(validating: "rc02-consumption"),
            generation: AuthorizationGeneration(1),
            decision: decision,
            evaluationInput: evaluationInput,
            registrySnapshot: registrySnapshot,
            policySnapshot: policySnapshot,
            issuedAt: phase4Time(),
            lifetimeRequest: AuthorizationLifetimeRequest(
                expiresAt: phase4Time(105), maximumLifetimeSeconds: 10
            )
        )
    }

    func validationContext(for authorization: Authorization) throws
        -> AuthorizationValidationContext
    {
        try Phase6Fixture().context(for: authorization)
    }
}

private func rc02Authority(
    id: String,
    roles: [HostAttestationRole],
    scope: HostAuthorityScope,
    boundary: HostCapabilityBoundary
) throws -> HostAuthority {
    try HostAuthorityValidator.validate(
        HostAuthorityClaim(
            id: HostAuthorityID(validating: id),
            roles: roles,
            scope: scope
        ),
        capabilityBoundary: boundary
    )
}

private func rc02ContextClaim() throws -> SecurityContextClaim {
    try SecurityContextClaim(
        id: ContextID(validating: "rc02-context"),
        version: .v1,
        subjectID: phase4Subject,
        tenantID: phase4Tenant,
        sessionBinding: .session(phase4Session),
        assurance: .multiFactor,
        authenticationMethods: [.knowledgeFactor, .possessionFactor],
        delegationID: nil,
        validity: phase4Validity(),
        authenticationAttestationID: HostAttestationID(
            validating: "rc02-context-attestation"
        )
    )
}

private func rc02MaximumCondition() throws -> PolicyCondition {
    let ranges = [0..<15, 15..<30, 30..<45, 45..<59]
    let groups = ranges.map { range in
        PolicyCondition.all(
            range.map { .predicate(.maximumInfluenceCount($0)) }
        )
    }
    return .all(groups)
}
