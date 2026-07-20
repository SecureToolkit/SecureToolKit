import SecureToolKitCore
import XCTest

struct Phase7VersionFixture: Sendable {
    let name: String
    let type: Any.Type
    let isSemantic: Bool
    let validate: @Sendable (UInt16) throws -> UInt16
}

let phase7VersionFixtures: [Phase7VersionFixture] = [
    .init(name: "semantic", type: Phase7SemanticVersion.self, isSemantic: true) {
        try Phase7SemanticVersion(validating: $0).generation
    },
    .init(name: "requirement", type: ConfirmationRequirementVersion.self, isSemantic: false) {
        try ConfirmationRequirementVersion(validating: $0).generation
    },
    .init(
        name: "prospective-authorization",
        type: ProspectiveAuthorizationBindingVersion.self,
        isSemantic: false
    ) { try ProspectiveAuthorizationBindingVersion(validating: $0).generation },
    .init(
        name: "presentation-facts",
        type: ConfirmationPresentationFactsVersion.self,
        isSemantic: false
    ) { try ConfirmationPresentationFactsVersion(validating: $0).generation },
    .init(
        name: "challenge-binding",
        type: ConfirmationChallengeBindingVersion.self,
        isSemantic: false
    ) { try ConfirmationChallengeBindingVersion(validating: $0).generation },
    .init(name: "challenge", type: ConfirmationChallengeVersion.self, isSemantic: false) {
        try ConfirmationChallengeVersion(validating: $0).generation
    },
    .init(
        name: "presentation-evidence",
        type: ConfirmationPresentationEvidenceVersion.self,
        isSemantic: false
    ) { try ConfirmationPresentationEvidenceVersion(validating: $0).generation },
    .init(
        name: "authority-evidence",
        type: ConfirmationAuthorityEvidenceVersion.self,
        isSemantic: false
    ) { try ConfirmationAuthorityEvidenceVersion(validating: $0).generation },
    .init(
        name: "artifact-binding",
        type: ConfirmationArtifactBindingVersion.self,
        isSemantic: false
    ) { try ConfirmationArtifactBindingVersion(validating: $0).generation },
    .init(name: "artifact", type: ConfirmationArtifactVersion.self, isSemantic: false) {
        try ConfirmationArtifactVersion(validating: $0).generation
    },
    .init(
        name: "confirmation-validation-context",
        type: ConfirmationValidationContextVersion.self,
        isSemantic: false
    ) { try ConfirmationValidationContextVersion(validating: $0).generation },
    .init(
        name: "eligibility",
        type: ConfirmedIssuanceEligibilityVersion.self,
        isSemantic: false
    ) { try ConfirmedIssuanceEligibilityVersion(validating: $0).generation },
    .init(
        name: "authorization-extension",
        type: Phase7AuthorizationExtensionVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationExtensionVersion(validating: $0).generation },
    .init(
        name: "authorization",
        type: Phase7AuthorizationVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationVersion(validating: $0).generation },
    .init(
        name: "authorization-consumption-binding",
        type: Phase7AuthorizationConsumptionBindingVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationConsumptionBindingVersion(validating: $0).generation },
    .init(
        name: "issuance-output",
        type: Phase7IssuanceOutputVersion.self,
        isSemantic: false
    ) { try Phase7IssuanceOutputVersion(validating: $0).generation },
    .init(
        name: "authorization-validation-context",
        type: Phase7AuthorizationValidationContextVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationValidationContextVersion(validating: $0).generation },
    .init(
        name: "authorization-reference",
        type: Phase7AuthorizationReferenceVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationReferenceVersion(validating: $0).generation },
    .init(
        name: "authorization-validation-result",
        type: Phase7AuthorizationValidationResultVersion.self,
        isSemantic: false
    ) { try Phase7AuthorizationValidationResultVersion(validating: $0).generation },
]

struct Phase7IdentifierFixture: Sendable {
    let name: String
    let field: Phase7Field
    let validate: @Sendable (String) throws -> String
}

let phase7IdentifierFixtures: [Phase7IdentifierFixture] = [
    .init(name: "challenge", field: .identifier) {
        try ConfirmationChallengeID(validating: $0).rawValue
    },
    .init(name: "confirmation", field: .identifier) {
        try ConfirmationID(validating: $0).rawValue
    },
    .init(name: "presentation-evidence", field: .identifier) {
        try ConfirmationPresentationEvidenceID(validating: $0).rawValue
    },
    .init(name: "authority-evidence", field: .identifier) {
        try ConfirmationAuthorityEvidenceID(validating: $0).rawValue
    },
    .init(name: "authorization", field: .identifier) {
        try Phase7AuthorizationID(validating: $0).rawValue
    },
    .init(name: "replay", field: .replayIdentity) {
        try Phase7ReplayID(validating: $0).rawValue
    },
    .init(name: "consumption", field: .consumptionIdentity) {
        try Phase7ConsumptionID(validating: $0).rawValue
    },
]

struct MalformedPhase7FailureDraft {
    var reasons: [Phase7FailureReason]
    var fields: [Phase7Field]
    var limits: [UInt64]

    func construct() -> Result<Phase7Failure, Phase7Failure> {
        if reasons.count > 1 || fields.count > 1 || limits.count > 1 {
            return .failure(Phase7Failure(reason: .duplicateField, field: .structure)!)
        }
        guard let reason = reasons.first else {
            return .failure(Phase7Failure(reason: .missingField, field: .structure)!)
        }
        guard
            let failure = Phase7Failure(
                reason: reason,
                field: fields.first,
                limit: limits.first
            )
        else {
            return .failure(Phase7Failure(reason: .unknownField, field: .structure)!)
        }
        return .success(failure)
    }
}

func phase7Failure(
    _ reason: Phase7FailureReason,
    field: Phase7Field? = nil,
    limit: UInt64? = nil
) -> Phase7Failure {
    Phase7Failure(reason: reason, field: field, limit: limit)!
}

func phase7ConfirmationDecision(
    obligations: [PolicyObligation] = []
) throws -> PolicyDecision {
    try phase5Decision(rules: [
        phase5Rule(
            id: "confirmation-rule",
            effect: .requireConfirmation,
            reason: .confirmationRuleMatched,
            obligations: obligations
        )
    ])
}

func phase7ObligatedAllowDecision(
    additionalObligations: [PolicyObligation] = []
) throws -> PolicyDecision {
    try phase5Decision(rules: [
        phase5Rule(obligations: [.requireConfirmation] + additionalObligations)
    ])
}

struct Phase7ProspectiveFixture {
    let phase6: Phase6Fixture
    let requirement: ConfirmationRequirement

    init(
        session: SecuritySessionBinding = .session(phase4Session),
        rules: [PolicyRule]? = nil
    ) throws {
        phase6 = try Phase6Fixture(
            session: session,
            rules: rules
                ?? [
                    phase5Rule(
                        id: "confirmation-rule",
                        effect: .requireConfirmation,
                        reason: .confirmationRuleMatched
                    )
                ]
        )
        requirement = try ConfirmationRequirement.derive(from: phase6.decision)
    }

    func prospectiveAuthorization(
        id: String = "phase7-authorization-1",
        generation: UInt64 = 1,
        replayID: String = "phase7-replay-1",
        consumptionID: String = "phase7-consumption-1",
        registrySnapshot: ToolRegistrySnapshot? = nil,
        policySnapshot: PolicySnapshot? = nil,
        issuedAt: UInt64 = 100,
        expiresAt: UInt64 = 105,
        maximumLifetime: UInt64 = 10,
        hostCapabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary
    ) throws -> ProspectiveAuthorizationBinding {
        try ProspectiveAuthorizationBinding.construct(
            requirement: requirement,
            hostCapabilityBoundary: hostCapabilityBoundary,
            authorizationID: Phase7AuthorizationID(validating: id),
            authorizationGeneration: generation,
            registrySnapshot: registrySnapshot ?? phase6.registrySnapshot,
            policySnapshot: policySnapshot ?? phase6.policySnapshot,
            issuedAt: phase4Time(issuedAt),
            lifetimeRequest: AuthorizationLifetimeRequest(
                expiresAt: phase4Time(expiresAt),
                maximumLifetimeSeconds: maximumLifetime
            ),
            replayID: Phase7ReplayID(validating: replayID),
            consumptionID: Phase7ConsumptionID(validating: consumptionID)
        )
    }

    func presentationFacts(
        challengeExpiresAt: UInt64 = 104
    ) throws -> ConfirmationPresentationFacts {
        try ConfirmationPresentationFacts.derive(
            from: prospectiveAuthorization(),
            challengeExpiresAt: phase4Time(challengeExpiresAt)
        )
    }
}

struct Phase7ChallengeFixture {
    let prospectiveFixture: Phase7ProspectiveFixture

    init(prospectiveFixture: Phase7ProspectiveFixture? = nil) throws {
        self.prospectiveFixture = try prospectiveFixture ?? Phase7ProspectiveFixture()
    }

    func challenge(
        challengeID: String = "phase7-challenge-1",
        challengeIssuedAt: UInt64 = 100,
        challengeExpiresAt: UInt64 = 104,
        requirement: ConfirmationRequirement? = nil,
        prospectiveAuthorization: ProspectiveAuthorizationBinding? = nil,
        presentationFacts: ConfirmationPresentationFacts? = nil,
        hostCapabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
        authorizationID: String = "phase7-authorization-1",
        authorizationGeneration: UInt64 = 1,
        registrySnapshot: ToolRegistrySnapshot? = nil,
        policySnapshot: PolicySnapshot? = nil,
        authorizationIssuedAt: UInt64 = 100,
        authorizationExpiresAt: UInt64 = 105,
        authorizationMaximumLifetime: UInt64 = 10,
        replayID: String = "phase7-replay-1",
        consumptionID: String = "phase7-consumption-1"
    ) throws -> ConfirmationChallenge {
        let suppliedRequirement = requirement ?? prospectiveFixture.requirement
        let suppliedProspective =
            try prospectiveAuthorization
            ?? prospectiveFixture.prospectiveAuthorization()
        let suppliedFacts =
            try presentationFacts
            ?? ConfirmationPresentationFacts.derive(
                from: suppliedProspective,
                challengeExpiresAt: phase4Time(challengeExpiresAt)
            )
        return try ConfirmationChallenge.construct(
            requirement: suppliedRequirement,
            prospectiveAuthorization: suppliedProspective,
            presentationFacts: suppliedFacts,
            challengeID: ConfirmationChallengeID(validating: challengeID),
            challengeIssuedAt: phase4Time(challengeIssuedAt),
            challengeExpiresAt: phase4Time(challengeExpiresAt),
            hostCapabilityBoundary: hostCapabilityBoundary,
            authorizationID: Phase7AuthorizationID(validating: authorizationID),
            authorizationGeneration: authorizationGeneration,
            registrySnapshot: registrySnapshot ?? prospectiveFixture.phase6.registrySnapshot,
            policySnapshot: policySnapshot ?? prospectiveFixture.phase6.policySnapshot,
            authorizationIssuedAt: phase4Time(authorizationIssuedAt),
            authorizationLifetimeRequest: AuthorizationLifetimeRequest(
                expiresAt: phase4Time(authorizationExpiresAt),
                maximumLifetimeSeconds: authorizationMaximumLifetime
            ),
            replayID: Phase7ReplayID(validating: replayID),
            consumptionID: Phase7ConsumptionID(validating: consumptionID)
        )
    }
}

struct Phase7PresentationEvidenceFixture {
    let challengeFixture: Phase7ChallengeFixture
    let challenge: ConfirmationChallenge

    init(challengeFixture: Phase7ChallengeFixture? = nil) throws {
        let fixture = try challengeFixture ?? Phase7ChallengeFixture()
        self.challengeFixture = fixture
        challenge = try fixture.challenge()
    }

    func evidence(
        challenge: ConfirmationChallenge? = nil,
        expectedChallengeBinding: ConfirmationChallengeBinding? = nil,
        retainExpectedChallengeBinding: Bool = true,
        evidenceID: String = "phase7-presentation-evidence-1",
        challengeID: String? = nil,
        presentationFacts: ConfirmationPresentationFacts? = nil,
        subjectID: SubjectID? = nil,
        hostAuthorityDomain: HostCapabilityBoundary = phase4HostCapabilityBoundary,
        presentedAt: UInt64 = 101,
        completeness: ConfirmationPresentationCompleteness = .allRequiredFieldsPresented,
        interaction: ConfirmationPresentationInteraction = .explicitBinaryChoice,
        authorizationID: String = "phase7-authorization-1",
        authorizationGeneration: UInt64 = 1,
        registrySnapshot: ToolRegistrySnapshot? = nil,
        policySnapshot: PolicySnapshot? = nil,
        authorizationIssuedAt: UInt64 = 100,
        authorizationExpiresAt: UInt64 = 105,
        authorizationMaximumLifetime: UInt64 = 10,
        replayID: String = "phase7-replay-1",
        consumptionID: String = "phase7-consumption-1"
    ) throws -> ConfirmationPresentationEvidence {
        let exactChallenge = challenge ?? self.challenge
        return try ConfirmationPresentationEvidence.construct(
            challenge: exactChallenge,
            expectedChallengeBinding: retainExpectedChallengeBinding
                ? expectedChallengeBinding ?? self.challenge.binding : nil,
            evidenceID: ConfirmationPresentationEvidenceID(validating: evidenceID),
            challengeID: ConfirmationChallengeID(
                validating: challengeID ?? exactChallenge.binding.challengeID.rawValue
            ),
            presentationFacts: presentationFacts ?? exactChallenge.binding.presentationFacts,
            subjectID: subjectID
                ?? exactChallenge.binding.prospectiveAuthorization.frozenAuthorizationBinding
                .subjectID,
            hostAuthorityDomain: hostAuthorityDomain,
            presentedAt: phase4Time(presentedAt),
            completeness: completeness,
            interaction: interaction,
            authorizationID: Phase7AuthorizationID(validating: authorizationID),
            authorizationGeneration: authorizationGeneration,
            registrySnapshot: registrySnapshot
                ?? challengeFixture.prospectiveFixture.phase6.registrySnapshot,
            policySnapshot: policySnapshot
                ?? challengeFixture.prospectiveFixture.phase6.policySnapshot,
            authorizationIssuedAt: phase4Time(authorizationIssuedAt),
            authorizationLifetimeRequest: AuthorizationLifetimeRequest(
                expiresAt: phase4Time(authorizationExpiresAt),
                maximumLifetimeSeconds: authorizationMaximumLifetime
            ),
            replayID: Phase7ReplayID(validating: replayID),
            consumptionID: Phase7ConsumptionID(validating: consumptionID)
        )
    }
}

struct Phase7AuthorityEvidenceFixture {
    let challengeFixture: Phase7ChallengeFixture
    let challenge: ConfirmationChallenge
    let presentationEvidence: ConfirmationPresentationEvidence
    let confirmationAuthority: ConfirmationAuthority

    init(
        rules: [PolicyRule]? = nil,
        challengeID: String = "phase7-challenge-1",
        challengeIssuedAt: UInt64 = 100,
        challengeExpiresAt: UInt64 = 104,
        presentedAt: UInt64 = 101,
        authorizationIssuedAt: UInt64 = 103,
        authorizationExpiresAt: UInt64 = 105
    ) throws {
        let fixture = try Phase7ChallengeFixture(
            prospectiveFixture: Phase7ProspectiveFixture(rules: rules)
        )
        let prospective = try fixture.prospectiveFixture.prospectiveAuthorization(
            issuedAt: authorizationIssuedAt,
            expiresAt: authorizationExpiresAt
        )
        let facts = try ConfirmationPresentationFacts.derive(
            from: prospective,
            challengeExpiresAt: phase4Time(challengeExpiresAt)
        )
        let controlledChallenge = try fixture.challenge(
            challengeID: challengeID,
            challengeIssuedAt: challengeIssuedAt,
            challengeExpiresAt: challengeExpiresAt,
            prospectiveAuthorization: prospective,
            presentationFacts: facts,
            authorizationIssuedAt: authorizationIssuedAt,
            authorizationExpiresAt: authorizationExpiresAt
        )
        let presentationFixture = try Phase7PresentationEvidenceFixture(
            challengeFixture: fixture
        )
        let controlledPresentationEvidence = try presentationFixture.evidence(
            challenge: controlledChallenge,
            expectedChallengeBinding: controlledChallenge.binding,
            presentationFacts: facts,
            presentedAt: presentedAt,
            authorizationIssuedAt: authorizationIssuedAt,
            authorizationExpiresAt: authorizationExpiresAt
        )
        let hostAuthority = prospective.frozenAuthorizationBinding.hostAuthority

        challengeFixture = fixture
        challenge = controlledChallenge
        presentationEvidence = controlledPresentationEvidence
        confirmationAuthority = try ConfirmationAuthority.establish(
            hostAuthorityDomain: hostAuthority,
            hostCapabilityBoundary: phase4HostCapabilityBoundary
        )
    }

    @discardableResult
    func authorityEvidence(
        challenge: ConfirmationChallenge? = nil,
        expectedChallengeBinding: ConfirmationChallengeBinding? = nil,
        retainExpectedChallengeBinding: Bool = true,
        presentationEvidence: ConfirmationPresentationEvidence? = nil,
        confirmationAuthority: ConfirmationAuthority? = nil,
        retainConfirmationAuthority: Bool = true,
        hostCapabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
        evidenceID: String = "phase7-authority-evidence-1",
        subjectID: SubjectID? = nil,
        tenantID: TenantID? = nil,
        sessionBinding: SecuritySessionBinding? = nil,
        delegationID: DelegationID? = nil,
        overrideDelegation: Bool = false,
        challengeID: String? = nil,
        presentationEvidenceID: String? = nil,
        response: ConfirmationResponse = .affirmative,
        confirmedAt: UInt64 = 102,
        authorityIssuedAt: UInt64 = 101,
        authorityExpiresAt: UInt64 = 110
    ) throws -> ConfirmationAuthorityEvidence {
        let exactChallenge = challenge ?? self.challenge
        let exactPresentationEvidence = presentationEvidence ?? self.presentationEvidence
        let frozen = exactChallenge.binding.prospectiveAuthorization.frozenAuthorizationBinding
        return try ConfirmationAuthorityEvidence.construct(
            challenge: exactChallenge,
            expectedChallengeBinding: retainExpectedChallengeBinding
                ? expectedChallengeBinding ?? self.challenge.binding : nil,
            presentationEvidence: exactPresentationEvidence,
            confirmationAuthority: retainConfirmationAuthority
                ? confirmationAuthority ?? self.confirmationAuthority : nil,
            hostCapabilityBoundary: hostCapabilityBoundary,
            evidenceID: ConfirmationAuthorityEvidenceID(validating: evidenceID),
            subjectID: subjectID ?? frozen.subjectID,
            tenantID: tenantID ?? frozen.tenantID,
            sessionBinding: sessionBinding ?? frozen.sessionBinding,
            delegationID: overrideDelegation ? delegationID : frozen.delegationID,
            challengeID: ConfirmationChallengeID(
                validating: challengeID ?? exactChallenge.binding.challengeID.rawValue
            ),
            presentationEvidenceID: ConfirmationPresentationEvidenceID(
                validating: presentationEvidenceID ?? exactPresentationEvidence.evidenceID.rawValue
            ),
            response: response,
            confirmedAt: phase4Time(confirmedAt),
            authorityIssuedAt: phase4Time(authorityIssuedAt),
            authorityExpiresAt: phase4Time(authorityExpiresAt)
        )
    }
}

struct Phase7ArtifactFixture {
    let authorityFixture: Phase7AuthorityEvidenceFixture
    let authorityEvidence: ConfirmationAuthorityEvidence

    init(
        rules: [PolicyRule]? = nil,
        challengeID: String = "phase7-challenge-1",
        challengeIssuedAt: UInt64 = 100,
        challengeExpiresAt: UInt64 = 104,
        presentedAt: UInt64 = 101,
        confirmedAt: UInt64 = 102,
        authorityIssuedAt: UInt64 = 101,
        authorityExpiresAt: UInt64 = 110,
        authorizationIssuedAt: UInt64 = 103,
        authorizationExpiresAt: UInt64 = 105
    ) throws {
        let fixture = try Phase7AuthorityEvidenceFixture(
            rules: rules,
            challengeID: challengeID,
            challengeIssuedAt: challengeIssuedAt,
            challengeExpiresAt: challengeExpiresAt,
            presentedAt: presentedAt,
            authorizationIssuedAt: authorizationIssuedAt,
            authorizationExpiresAt: authorizationExpiresAt
        )
        authorityFixture = fixture
        authorityEvidence = try fixture.authorityEvidence(
            confirmedAt: confirmedAt,
            authorityIssuedAt: authorityIssuedAt,
            authorityExpiresAt: authorityExpiresAt
        )
    }

    @discardableResult
    func artifact(
        challenge: ConfirmationChallenge? = nil,
        expectedChallengeBinding: ConfirmationChallengeBinding? = nil,
        retainExpectedChallengeBinding: Bool = true,
        presentationEvidence: ConfirmationPresentationEvidence? = nil,
        confirmationAuthorityEvidence: ConfirmationAuthorityEvidence? = nil,
        hostCapabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
        confirmationID: String = "phase7-confirmation-1",
        response: ConfirmationResponse = .affirmative,
        confirmedAt: UInt64 = 102,
        confirmationExpiresAt: UInt64 = 105
    ) throws -> ConfirmationArtifact {
        try ConfirmationArtifact.construct(
            challenge: challenge ?? authorityFixture.challenge,
            expectedChallengeBinding: retainExpectedChallengeBinding
                ? expectedChallengeBinding ?? authorityFixture.challenge.binding : nil,
            presentationEvidence: presentationEvidence ?? authorityFixture.presentationEvidence,
            confirmationAuthorityEvidence: confirmationAuthorityEvidence ?? authorityEvidence,
            hostCapabilityBoundary: hostCapabilityBoundary,
            confirmationID: ConfirmationID(validating: confirmationID),
            response: response,
            confirmedAt: phase4Time(confirmedAt),
            confirmationExpiresAt: phase4Time(confirmationExpiresAt)
        )
    }
}

struct Phase7ValidationFixture: Sendable {
    let artifactFixture: Phase7ArtifactFixture
    let artifact: ConfirmationArtifact
    let context: ConfirmationValidationContext

    init(
        rules: [PolicyRule]? = nil,
        challengeID: String = "phase7-challenge-1",
        challengeIssuedAt: UInt64 = 100,
        challengeExpiresAt: UInt64 = 104,
        presentedAt: UInt64 = 101,
        confirmedAt: UInt64 = 102,
        authorityIssuedAt: UInt64 = 101,
        authorityExpiresAt: UInt64 = 110,
        authorizationIssuedAt: UInt64 = 103,
        authorizationExpiresAt: UInt64 = 105,
        confirmationExpiresAt: UInt64 = 105,
        confirmationID: String = "phase7-confirmation-1",
        validationTime: UInt64? = nil
    ) throws {
        let fixture = try Phase7ArtifactFixture(
            rules: rules,
            challengeID: challengeID,
            challengeIssuedAt: challengeIssuedAt,
            challengeExpiresAt: challengeExpiresAt,
            presentedAt: presentedAt,
            confirmedAt: confirmedAt,
            authorityIssuedAt: authorityIssuedAt,
            authorityExpiresAt: authorityExpiresAt,
            authorizationIssuedAt: authorizationIssuedAt,
            authorizationExpiresAt: authorizationExpiresAt
        )
        let controlledArtifact = try fixture.artifact(
            confirmationID: confirmationID,
            confirmedAt: confirmedAt,
            confirmationExpiresAt: confirmationExpiresAt
        )
        artifactFixture = fixture
        artifact = controlledArtifact
        context = ConfirmationValidationContext(
            expectedRequirement: fixture.authorityFixture.challenge.binding.requirement,
            expectedProspectiveAuthorization: fixture.authorityFixture.challenge.binding
                .prospectiveAuthorization,
            expectedChallengeID: fixture.authorityFixture.challenge.binding.challengeID,
            expectedConfirmationID: controlledArtifact.binding.confirmationID,
            expectedChallengeBinding: fixture.authorityFixture.challenge.binding,
            expectedArtifactBinding: controlledArtifact.binding,
            expectedPresentationEvidence: fixture.authorityFixture.presentationEvidence,
            expectedConfirmationAuthorityEvidence: fixture.authorityEvidence,
            expectedHostAuthorityDomain: fixture.authorityFixture.challenge.binding
                .prospectiveAuthorization.frozenAuthorizationBinding.hostAuthority,
            validationTime: try phase4Time(validationTime ?? authorizationIssuedAt)
        )
    }

    func validationContext(
        expectedRequirement: ConfirmationRequirement? = nil,
        expectedProspectiveAuthorization: ProspectiveAuthorizationBinding? = nil,
        expectedChallengeID: ConfirmationChallengeID? = nil,
        expectedConfirmationID: ConfirmationID? = nil,
        expectedChallengeBinding: ConfirmationChallengeBinding? = nil,
        expectedArtifactBinding: ConfirmationArtifactBinding? = nil,
        expectedPresentationEvidence: ConfirmationPresentationEvidence? = nil,
        expectedConfirmationAuthorityEvidence: ConfirmationAuthorityEvidence? = nil,
        expectedHostAuthorityDomain: HostAuthority? = nil,
        validationTime: UInt64? = nil
    ) throws -> ConfirmationValidationContext {
        ConfirmationValidationContext(
            expectedRequirement: expectedRequirement ?? context.expectedRequirement,
            expectedProspectiveAuthorization: expectedProspectiveAuthorization
                ?? context.expectedProspectiveAuthorization,
            expectedChallengeID: expectedChallengeID ?? context.expectedChallengeID,
            expectedConfirmationID: expectedConfirmationID ?? context.expectedConfirmationID,
            expectedChallengeBinding: expectedChallengeBinding ?? context.expectedChallengeBinding,
            expectedArtifactBinding: expectedArtifactBinding ?? context.expectedArtifactBinding,
            expectedPresentationEvidence: expectedPresentationEvidence
                ?? context.expectedPresentationEvidence,
            expectedConfirmationAuthorityEvidence: expectedConfirmationAuthorityEvidence
                ?? context.expectedConfirmationAuthorityEvidence,
            expectedHostAuthorityDomain: expectedHostAuthorityDomain
                ?? context.expectedHostAuthorityDomain,
            validationTime: try phase4Time(validationTime ?? context.validationTime.value)
        )
    }

    @discardableResult
    func eligibility(
        challenge: ConfirmationChallenge? = nil,
        artifact: ConfirmationArtifact? = nil,
        context: ConfirmationValidationContext? = nil,
        hostCapabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
        validationTime: UInt64? = nil
    ) throws -> ConfirmedIssuanceEligibility {
        try ConfirmedIssuanceEligibility.validate(
            challenge: challenge ?? artifactFixture.authorityFixture.challenge,
            artifact: artifact ?? self.artifact,
            context: context ?? self.context,
            hostCapabilityBoundary: hostCapabilityBoundary,
            validationTime: try phase4Time(validationTime ?? self.context.validationTime.value)
        )
    }
}

struct Phase7ConfirmedAuthorizationFixture: Sendable {
    let validation: Phase7ValidationFixture
    let eligibility: ConfirmedIssuanceEligibility
    let phase6: Phase6Fixture

    init(
        rules: [PolicyRule]? = nil,
        challengeID: String = "phase7-challenge-1",
        confirmationID: String = "phase7-confirmation-1",
        confirmedAt: UInt64 = 102,
        authorizationIssuedAt: UInt64 = 103,
        authorizationExpiresAt: UInt64 = 105,
        confirmationExpiresAt: UInt64 = 105
    ) throws {
        let exactValidation = try Phase7ValidationFixture(
            rules: rules,
            challengeID: challengeID,
            confirmedAt: confirmedAt,
            authorizationIssuedAt: authorizationIssuedAt,
            authorizationExpiresAt: authorizationExpiresAt,
            confirmationExpiresAt: confirmationExpiresAt,
            confirmationID: confirmationID
        )
        validation = exactValidation
        eligibility = try exactValidation.eligibility()
        phase6 =
            exactValidation.artifactFixture.authorityFixture.challengeFixture
            .prospectiveFixture.phase6
    }

    func authorization(
        eligibility: ConfirmedIssuanceEligibility? = nil,
        hostCapabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
        id: String = "phase7-authorization-1",
        replayID: String = "phase7-replay-1",
        consumptionID: String = "phase7-consumption-1",
        generation: UInt64 = 1,
        decision: PolicyDecision? = nil,
        evaluationInput: EvaluationInput? = nil,
        registrySnapshot: ToolRegistrySnapshot? = nil,
        policySnapshot: PolicySnapshot? = nil,
        issuedAt: UInt64 = 103,
        expiresAt: UInt64 = 105,
        maximumLifetime: UInt64 = 10
    ) throws -> Phase7Authorization {
        try Phase7Authorization.construct(
            eligibility: eligibility ?? self.eligibility,
            hostCapabilityBoundary: hostCapabilityBoundary,
            id: Phase7AuthorizationID(validating: id),
            replayID: Phase7ReplayID(validating: replayID),
            consumptionID: Phase7ConsumptionID(validating: consumptionID),
            generation: generation,
            decision: decision ?? phase6.decision,
            evaluationInput: evaluationInput ?? phase6.evaluationInput,
            registrySnapshot: registrySnapshot ?? phase6.registrySnapshot,
            policySnapshot: policySnapshot ?? phase6.policySnapshot,
            issuedAt: phase4Time(issuedAt),
            lifetimeRequest: AuthorizationLifetimeRequest(
                expiresAt: phase4Time(expiresAt),
                maximumLifetimeSeconds: maximumLifetime
            )
        )
    }
}

struct Phase7IssuanceFixture: Sendable {
    let authorizationFixture: Phase7ConfirmedAuthorizationFixture
    let authorization: Phase7Authorization

    init(
        rules: [PolicyRule]? = nil,
        challengeID: String = "phase7-challenge-1",
        confirmationID: String = "phase7-confirmation-1",
        confirmedAt: UInt64 = 102,
        authorizationIssuedAt: UInt64 = 103,
        authorizationExpiresAt: UInt64 = 105,
        confirmationExpiresAt: UInt64 = 105
    ) throws {
        let fixture = try Phase7ConfirmedAuthorizationFixture(
            rules: rules,
            challengeID: challengeID,
            confirmationID: confirmationID,
            confirmedAt: confirmedAt,
            authorizationIssuedAt: authorizationIssuedAt,
            authorizationExpiresAt: authorizationExpiresAt,
            confirmationExpiresAt: confirmationExpiresAt
        )
        authorizationFixture = fixture
        authorization = try fixture.authorization(
            issuedAt: authorizationIssuedAt,
            expiresAt: authorizationExpiresAt
        )
    }

    func output(
        authorization: Phase7Authorization? = nil,
        prospectiveAuthorization: ProspectiveAuthorizationBinding? = nil,
        frozenAuthorizationBinding: AuthorizationBinding? = nil,
        requirement: ConfirmationRequirement? = nil,
        challengeBinding: ConfirmationChallengeBinding? = nil,
        artifactBinding: ConfirmationArtifactBinding? = nil,
        replayID: Phase7ReplayID? = nil,
        consumptionID: Phase7ConsumptionID? = nil,
        hostCapabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary
    ) throws -> Phase7IssuanceOutput {
        let exactAuthorization = authorization ?? self.authorization
        let prospective =
            prospectiveAuthorization
            ?? authorizationFixture.eligibility.prospectiveAuthorization
        return try Phase7IssuanceOutput.construct(
            authorization: exactAuthorization,
            prospectiveAuthorization: prospective,
            frozenAuthorizationBinding: frozenAuthorizationBinding
                ?? prospective.frozenAuthorizationBinding,
            requirement: requirement ?? authorizationFixture.eligibility.requirement,
            challengeBinding: challengeBinding
                ?? authorizationFixture.eligibility.challengeBinding,
            artifactBinding: artifactBinding ?? authorizationFixture.eligibility.artifactBinding,
            replayID: replayID ?? prospective.replayID,
            consumptionID: consumptionID ?? prospective.consumptionID,
            hostCapabilityBoundary: hostCapabilityBoundary
        )
    }
}

struct Phase7AuthorizationValidationFixture: Sendable {
    let issuance: Phase7IssuanceFixture
    let output: Phase7IssuanceOutput
    let context: Phase7AuthorizationValidationContext

    init(
        rules: [PolicyRule]? = nil,
        challengeID: String = "phase7-challenge-1",
        confirmationID: String = "phase7-confirmation-1",
        confirmedAt: UInt64 = 102,
        authorizationIssuedAt: UInt64 = 103,
        authorizationExpiresAt: UInt64 = 105,
        confirmationExpiresAt: UInt64 = 105
    ) throws {
        let exact = try Phase7IssuanceFixture(
            rules: rules,
            challengeID: challengeID,
            confirmationID: confirmationID,
            confirmedAt: confirmedAt,
            authorizationIssuedAt: authorizationIssuedAt,
            authorizationExpiresAt: authorizationExpiresAt,
            confirmationExpiresAt: confirmationExpiresAt
        )
        issuance = exact
        output = try exact.output()
        let authorization = exact.authorization
        let binding = authorization.binding
        let frozen = AuthorizationValidationContext(
            authorizationID: try AuthorizationID(validating: authorization.id.rawValue),
            version: .v1,
            generation: authorization.generation,
            policyDecision: binding.policyDecision,
            evaluationInput: binding.evaluationInput,
            canonicalRequest: binding.canonicalRequest,
            toolDefinition: binding.toolDefinition,
            registrySnapshot: binding.registrySnapshot,
            policySnapshot: binding.policySnapshot,
            subjectID: binding.subjectID,
            tenantID: binding.tenantID,
            sessionBinding: binding.sessionBinding,
            delegationID: binding.delegationID,
            scope: try AuthorizationScopeClaim(
                capabilities: authorization.scope.capabilities,
                resources: authorization.scope.resources
            ),
            lifetime: AuthorizationLifetimeExpectation(
                issuedAt: authorization.lifetime.issuedAt,
                expiresAt: authorization.lifetime.expiresAt,
                maximumLifetimeSeconds: authorization.lifetime.maximumLifetimeSeconds
            ),
            replayID: try AuthorizationReplayID(
                validating: authorization.replay.replayID.rawValue),
            consumptionID: try AuthorizationConsumptionID(
                validating: authorization.replay.consumptionID.rawValue)
        )
        let artifact = authorization.confirmation.artifactBinding
        context = Phase7AuthorizationValidationContext(
            frozenContext: frozen,
            expectedRequirement: authorization.confirmation.requirement,
            expectedChallengeID: authorization.confirmation.challengeBinding.challengeID,
            expectedConfirmationID: artifact.confirmationID,
            expectedChallengeBinding: authorization.confirmation.challengeBinding,
            expectedArtifactBinding: artifact,
            expectedPresentationEvidence: artifact.presentationEvidence,
            expectedConfirmationAuthorityEvidence: artifact.confirmationAuthorityEvidence,
            expectedHostAuthorityDomain: binding.hostAuthority
        )
    }

    func validate(
        authorization: Phase7Authorization? = nil,
        submittedBinding: Phase7AuthorizationConsumptionBinding? = nil,
        context: Phase7AuthorizationValidationContext? = nil,
        hostCapabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
        validationTime: UInt64 = 103
    ) -> Phase7AuthorizationValidationResult {
        Phase7AuthorizationValidator.validate(
            authorization: authorization ?? issuance.authorization,
            submittedConsumptionBinding: submittedBinding ?? output.consumptionBinding,
            context: context ?? self.context,
            hostCapabilityBoundary: hostCapabilityBoundary,
            validationTime: try! phase4Time(validationTime)
        )
    }
}

func phase7ResourceFreeProspectiveAuthorization() throws
    -> ProspectiveAuthorizationBinding
{
    let schema = try makePhase3Schema(id: "phase7-resource-free", fields: [])
    let definition = try makeDefinition(
        schemaID: schema.id.rawValue,
        schemaDefinition: schema
    )
    let registry = try makeInitialSnapshot(definitions: [definition])
    let lookup = try registry.lookup(toolID: definition.toolID, version: definition.version)
    let proposal = try makePhase3Proposal(arguments: StructuredObject(fields: []))
    let assessment = try makePhase3ProposalAssessment(
        proposal: proposal,
        capabilityBoundary: phase4HostCapabilityBoundary
    )
    let canonicalRequest = try SchemaValidator.canonicalRequest(
        for: lookup,
        schema: schema,
        proposal: proposal,
        proposalAssessment: assessment,
        hostCapabilityBoundary: phase4HostCapabilityBoundary,
        canonicalizationVersion: .v1
    )
    let authorityScope = try HostAuthorityScope(
        capabilities: [.financialTransfer],
        resources: []
    )
    let authority = try phase4Authority(scope: authorityScope)
    let intentBinding = try phase4IntentBinding(
        target: .exactRequest(canonicalRequest),
        resources: []
    )
    let attestations = try phase4ValidatedAttestations(
        authority: authority,
        intentBinding: intentBinding
    )
    let context = try phase4SecurityContext(attestations: attestations)
    let intent = try phase4Intent(
        target: .exactRequest(canonicalRequest),
        lookup: lookup,
        resources: [],
        attestations: attestations
    )
    let provenance = try phase4Provenance(
        proposalAssessment: canonicalRequest.proposalAssessment,
        attestations: attestations
    )
    let influences = try phase4Influences(
        provenance: provenance,
        proposalAssessment: canonicalRequest.proposalAssessment,
        attestations: attestations
    )
    let input = try EvaluationInputValidator.validate(
        version: .v1,
        canonicalRequest: canonicalRequest,
        lookup: lookup,
        intent: intent,
        securityContext: context,
        requestedScope: EvaluationScopeClaim(
            capabilityScope: IntentCapabilityScope(capabilities: [.financialTransfer]),
            resourceScope: IntentResourceScope(resources: [])
        ),
        provenance: provenance,
        influences: influences,
        hostCapabilityBoundary: phase4HostCapabilityBoundary,
        evaluationTime: phase4Time(),
        renewalGeneration: IntentRenewalGeneration(1)
    )
    let policy = try phase5Snapshot(policies: [
        phase5Policy(rules: [
            phase5Rule(
                id: "resource-free-confirmation",
                effect: .requireConfirmation,
                reason: .confirmationRuleMatched,
                constraints: phase5Constraint(resources: [])
            )
        ])
    ])
    let decision = try PolicyEvaluator.evaluate(
        decisionID: DecisionID(validating: "resource-free-confirmation"),
        input: input,
        snapshot: policy,
        hostCapabilityBoundary: phase4HostCapabilityBoundary,
        policyID: phase5PolicyID,
        policyVersion: phase5PolicyVersion
    )
    return try ProspectiveAuthorizationBinding.construct(
        requirement: ConfirmationRequirement.derive(from: decision),
        hostCapabilityBoundary: phase4HostCapabilityBoundary,
        authorizationID: Phase7AuthorizationID(validating: "resource-free-authorization"),
        authorizationGeneration: 1,
        registrySnapshot: registry,
        policySnapshot: policy,
        issuedAt: phase4Time(),
        lifetimeRequest: AuthorizationLifetimeRequest(
            expiresAt: phase4Time(105),
            maximumLifetimeSeconds: 10
        ),
        replayID: Phase7ReplayID(validating: "resource-free-replay"),
        consumptionID: Phase7ConsumptionID(validating: "resource-free-consumption")
    )
}

enum ConfirmationRequirementDraftValue {
    case representationVersion(UInt16)
    case semanticVersion(UInt16)
    case kind(ConfirmationRequirementKind?)
    case policyDecision(PolicyDecision)
}

struct ConfirmationRequirementDraftOccurrence {
    let name: String
    let value: ConfirmationRequirementDraftValue
}

struct MalformedConfirmationRequirementDraft {
    static let fieldOrder = [
        "representationVersion", "semanticVersion", "kind", "policyDecision",
    ]

    var occurrences: [ConfirmationRequirementDraftOccurrence]

    static func exact(
        decision: PolicyDecision
    ) -> Self {
        Self(occurrences: [
            .init(name: "representationVersion", value: .representationVersion(1)),
            .init(name: "semanticVersion", value: .semanticVersion(1)),
            .init(name: "kind", value: .kind(.humanConfirmationRequired)),
            .init(name: "policyDecision", value: .policyDecision(decision)),
        ])
    }

    func construct() -> Result<ConfirmationRequirement, Phase7Failure> {
        guard occurrences.count <= Phase7Limits.maximumStructuralNodes else {
            return .failure(
                phase7Failure(
                    .limitExceeded,
                    field: .structure,
                    limit: UInt64(Phase7Limits.maximumStructuralNodes)
                ))
        }

        let known = Set(Self.fieldOrder)
        if occurrences.contains(where: { !known.contains($0.name) }) {
            return .failure(phase7Failure(.unknownField, field: .structure))
        }
        for name in Self.fieldOrder where occurrences.filter({ $0.name == name }).count > 1 {
            return .failure(phase7Failure(.duplicateField, field: .structure))
        }
        for name in Self.fieldOrder where !occurrences.contains(where: { $0.name == name }) {
            return .failure(phase7Failure(.missingField, field: .structure))
        }

        guard
            case .representationVersion(let representationGeneration) = value(
                named: "representationVersion")
        else {
            return .failure(phase7Failure(.invalidRequirement, field: .representationVersion))
        }
        do {
            _ = try ConfirmationRequirementVersion(validating: representationGeneration)
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(phase7Failure(.invalidRequirement, field: .representationVersion))
        }

        guard case .semanticVersion(let semanticGeneration) = value(named: "semanticVersion") else {
            return .failure(phase7Failure(.invalidRequirement, field: .semanticVersion))
        }
        do {
            _ = try Phase7SemanticVersion(validating: semanticGeneration)
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(phase7Failure(.invalidRequirement, field: .semanticVersion))
        }

        guard case .kind(.some(.humanConfirmationRequired)) = value(named: "kind") else {
            return .failure(phase7Failure(.invalidRequirement, field: .requirement))
        }
        guard case .policyDecision(let decision) = value(named: "policyDecision") else {
            return .failure(phase7Failure(.invalidRequirement, field: .policy))
        }

        do {
            return .success(try ConfirmationRequirement.derive(from: decision))
        } catch let failure as Phase7Failure {
            return .failure(failure)
        } catch {
            return .failure(phase7Failure(.invalidRequirement, field: .requirement))
        }
    }

    private func value(named name: String) -> ConfirmationRequirementDraftValue? {
        occurrences.first(where: { $0.name == name })?.value
    }
}

func phase7RequirementFailure(
    _ result: Result<ConfirmationRequirement, Phase7Failure>
) -> Phase7Failure {
    switch result {
    case .success:
        XCTFail("Expected Confirmation Requirement construction to fail")
        return phase7Failure(.invalidRequirement, field: .requirement)
    case .failure(let failure):
        return failure
    }
}
