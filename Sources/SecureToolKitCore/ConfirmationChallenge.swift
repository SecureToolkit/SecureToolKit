/// Complete immutable pre-response binding for one human-confirmation Challenge.
///
/// This value is controlled evidence only. It contains no response, Confirmation
/// Identity, post-response evidence, Artifact, Eligibility, Authorization,
/// Validation result, final Consumption binding, or Execution state. Its only
/// production construction path is ``ConfirmationChallenge.construct``.
public struct ConfirmationChallengeBinding: Sendable, Hashable {
    /// Closed Challenge Binding representation version.
    public let representationVersion: ConfirmationChallengeBindingVersion
    /// Closed Phase 7 semantic version.
    public let semanticVersion: Phase7SemanticVersion
    /// Exact Host-supplied Challenge correlation identity.
    public let challengeID: ConfirmationChallengeID
    /// Exact controlled confirmation Requirement.
    public let requirement: ConfirmationRequirement
    /// Exact controlled prospective Authorization binding.
    public let prospectiveAuthorization: ProspectiveAuthorizationBinding
    /// Inclusive explicit Host-supplied Challenge issue time.
    public let challengeIssuedAt: EpochSeconds
    /// Exclusive explicit Host-supplied Challenge expiry.
    public let challengeExpiresAt: EpochSeconds
    /// Exact core-owned response tuple in protocol order.
    public let permittedResponses: [ConfirmationResponse]
    /// Exact controlled security facts for presentation.
    public let presentationFacts: ConfirmationPresentationFacts

    fileprivate init(
        challengeID: ConfirmationChallengeID,
        requirement: ConfirmationRequirement,
        prospectiveAuthorization: ProspectiveAuthorizationBinding,
        challengeIssuedAt: EpochSeconds,
        challengeExpiresAt: EpochSeconds,
        presentationFacts: ConfirmationPresentationFacts
    ) {
        representationVersion = .v1
        semanticVersion = .v1
        self.challengeID = challengeID
        self.requirement = requirement
        self.prospectiveAuthorization = prospectiveAuthorization
        self.challengeIssuedAt = challengeIssuedAt
        self.challengeExpiresAt = challengeExpiresAt
        permittedResponses = [.affirmative, .nonAffirmative]
        self.presentationFacts = presentationFacts
    }
}

/// Immutable pre-response human-confirmation Challenge evidence.
///
/// A Challenge grants no authority and proves no presentation or response. It
/// is not an Authorization, Validation result, Consumption record, or permission
/// to Execute. Construction is restricted to ``construct`` and reads no clock.
public struct ConfirmationChallenge: Sendable, Hashable {
    /// Closed Challenge representation version.
    public let representationVersion: ConfirmationChallengeVersion
    /// Exact complete controlled Challenge Binding.
    public let binding: ConfirmationChallengeBinding

    private init(binding: ConfirmationChallengeBinding) {
        representationVersion = .v1
        self.binding = binding
    }

    /// Constructs one exact pre-response Challenge or returns no controlled value.
    ///
    /// The transition independently reconstructs the prospective binding from
    /// genuine retained Host inputs, checks the supplied Requirement and
    /// Presentation Facts against their controlling values, validates explicit
    /// inclusive/exclusive Challenge time, and owns the exact response tuple.
    /// It is pure and makes no trusted-time, authenticity, replay-prevention, or
    /// atomicity claim. Validation remains non-consuming. The Host must retain
    /// the genuine boundary, obtain authenticated Confirmation Authority, and
    /// later atomically Consume the final exact binding before keeping Execution
    /// outside this library:
    ///
    /// ```text
    /// 1. freeze input; 2. evaluate Policy; 3. derive Requirement;
    /// 4. construct prospective binding; 5. derive Presentation Facts;
    /// 6. construct Challenge; 7. present exact facts and collect response;
    /// 8. construct affirmative Artifact; 9. validate to Eligibility;
    /// 10. repeat issuance checks; 11. construct Phase 7 Authorization;
    /// 12. construct final Consumption binding; 13. validate Authorization;
    /// 14. Host atomically consumes once; 15. Host may then execute.
    /// ```
    public static func construct(
        requirement: ConfirmationRequirement,
        prospectiveAuthorization: ProspectiveAuthorizationBinding,
        presentationFacts: ConfirmationPresentationFacts,
        challengeID: ConfirmationChallengeID,
        challengeIssuedAt: EpochSeconds,
        challengeExpiresAt: EpochSeconds,
        hostCapabilityBoundary: HostCapabilityBoundary,
        authorizationID: Phase7AuthorizationID,
        authorizationGeneration: UInt64,
        registrySnapshot: ToolRegistrySnapshot,
        policySnapshot: PolicySnapshot,
        authorizationIssuedAt: EpochSeconds,
        authorizationLifetimeRequest: AuthorizationLifetimeRequest,
        replayID: Phase7ReplayID,
        consumptionID: Phase7ConsumptionID
    ) throws -> Self {
        try validateCollectionLimits(presentationFacts)

        let rederivedRequirement = try ConfirmationRequirement.derive(
            from: prospectiveAuthorization.frozenAuthorizationBinding.policyDecision
        )
        guard requirement == rederivedRequirement else {
            throw Phase7Failure.make(.invalidRequirement, field: .requirement)
        }

        let reconstructedProspective = try ProspectiveAuthorizationBinding.construct(
            requirement: requirement,
            hostCapabilityBoundary: hostCapabilityBoundary,
            authorizationID: authorizationID,
            authorizationGeneration: authorizationGeneration,
            registrySnapshot: registrySnapshot,
            policySnapshot: policySnapshot,
            issuedAt: authorizationIssuedAt,
            lifetimeRequest: authorizationLifetimeRequest,
            replayID: replayID,
            consumptionID: consumptionID
        )
        guard reconstructedProspective == prospectiveAuthorization else {
            throw Phase7Failure.make(
                .prospectiveAuthorizationMismatch,
                field: .prospectiveAuthorization
            )
        }

        try validatePresentationFacts(
            presentationFacts,
            prospectiveAuthorization: prospectiveAuthorization,
            challengeExpiresAt: challengeExpiresAt
        )
        guard challengeIssuedAt >= prospectiveAuthorization.freshness.evaluationTime,
            challengeIssuedAt <= prospectiveAuthorization.lifetime.issuedAt
        else {
            throw Phase7Failure.make(.invalidTimeOrder, field: .challengeLifetime)
        }
        _ = try Phase7TimeArithmetic.challengeDuration(
            issuedAt: challengeIssuedAt.value,
            expiresAt: challengeExpiresAt.value
        )

        let binding = ConfirmationChallengeBinding(
            challengeID: challengeID,
            requirement: requirement,
            prospectiveAuthorization: prospectiveAuthorization,
            challengeIssuedAt: challengeIssuedAt,
            challengeExpiresAt: challengeExpiresAt,
            presentationFacts: presentationFacts
        )
        return Self(binding: binding)
    }

    private static func validateCollectionLimits(
        _ facts: ConfirmationPresentationFacts
    ) throws {
        let aggregate =
            Phase7Limits.permittedResponseCount
            + facts.effectiveCapabilities.count
            + facts.effectiveResources.count
            + facts.decisionReasons.count
            + facts.obligations.count
        guard aggregate <= Phase7Limits.maximumChallengeBindingCollectionMembers else {
            throw Phase7Failure.limitExceeded(
                field: .structure,
                limit: UInt64(Phase7Limits.maximumChallengeBindingCollectionMembers)
            )
        }
    }

    private static func validatePresentationFacts(
        _ facts: ConfirmationPresentationFacts,
        prospectiveAuthorization: ProspectiveAuthorizationBinding,
        challengeExpiresAt: EpochSeconds
    ) throws {
        let binding = prospectiveAuthorization.frozenAuthorizationBinding
        let definition = binding.toolDefinition

        guard facts.subjectID == binding.subjectID else {
            throw Phase7Failure.make(.subjectMismatch, field: .subject)
        }
        guard facts.tenantID == binding.tenantID else {
            throw Phase7Failure.make(.tenantMismatch, field: .tenant)
        }
        guard
            facts.decisionOutcome == binding.policyDecision.outcome,
            facts.decisionReasons == binding.policyDecision.reasons,
            facts.obligations == binding.policyDecision.obligations
        else {
            throw Phase7Failure.make(.policyMismatch, field: .policy)
        }
        guard facts.effectiveCapabilities == prospectiveAuthorization.effectiveScope.capabilities
        else {
            throw Phase7Failure.make(.scopeMismatch, field: .capabilities)
        }
        guard facts.effectiveResources == prospectiveAuthorization.effectiveScope.resources else {
            throw Phase7Failure.make(.scopeMismatch, field: .resources)
        }
        guard
            facts.toolID == definition.toolID,
            facts.toolVersion == definition.version,
            facts.toolDefinitionID == definition.id,
            facts.toolTitle == definition.metadata.display.title,
            facts.toolSafeSummary == definition.metadata.display.safeSummary,
            facts.risk == definition.metadata.security.risk,
            facts.sideEffect == definition.metadata.security.sideEffect,
            facts.reversibility == definition.metadata.security.reversibility
        else {
            throw Phase7Failure.make(.presentationMismatch, field: .presentation)
        }
        guard
            facts.evaluationTime == prospectiveAuthorization.freshness.evaluationTime,
            facts.challengeExpiresAt == challengeExpiresAt,
            facts.authorizationIssuedAt == prospectiveAuthorization.lifetime.issuedAt,
            facts.authorizationExpiresAt == prospectiveAuthorization.lifetime.expiresAt
        else {
            throw Phase7Failure.make(.presentationMismatch, field: .presentation)
        }

        let expected = try ConfirmationPresentationFacts.derive(
            from: prospectiveAuthorization,
            challengeExpiresAt: challengeExpiresAt
        )
        guard facts == expected else {
            throw Phase7Failure.make(.presentationMismatch, field: .presentation)
        }
    }
}
