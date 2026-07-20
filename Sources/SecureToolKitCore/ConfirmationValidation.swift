/// Independently retained Host expectations for pure Confirmation Validation.
///
/// This value is an immutable, non-authoritative expectation record. The Host
/// must construct it from state retained independently before validating the
/// Artifact; copying values from the Artifact under validation is
/// non-conforming. The genuine opaque Host boundary and explicit validation
/// time are also supplied separately to ``ConfirmedIssuanceEligibility.validate``.
/// Validation is deterministic and non-consuming. This Context grants no
/// Authorization, Consumption, or Execution authority.
public struct ConfirmationValidationContext: Sendable, Hashable {
    /// Closed Confirmation Validation Context representation version.
    public let representationVersion: ConfirmationValidationContextVersion
    /// Closed Phase 7 semantic version.
    public let semanticVersion: Phase7SemanticVersion
    /// Independently retained exact Confirmation Requirement.
    public let expectedRequirement: ConfirmationRequirement
    /// Independently retained exact prospective Authorization binding.
    public let expectedProspectiveAuthorization: ProspectiveAuthorizationBinding
    /// Independently retained exact Challenge correlation identity.
    public let expectedChallengeID: ConfirmationChallengeID
    /// Independently retained exact Confirmation correlation identity.
    public let expectedConfirmationID: ConfirmationID
    /// Independently retained exact complete Challenge Binding.
    public let expectedChallengeBinding: ConfirmationChallengeBinding
    /// Independently retained exact complete Artifact Binding.
    public let expectedArtifactBinding: ConfirmationArtifactBinding
    /// Independently retained exact Presentation Evidence.
    public let expectedPresentationEvidence: ConfirmationPresentationEvidence
    /// Independently retained exact Confirmation Authority Evidence.
    public let expectedConfirmationAuthorityEvidence: ConfirmationAuthorityEvidence
    /// Independently retained opaque Host authority domain.
    public let expectedHostAuthorityDomain: HostAuthority
    /// Explicit validation time expected to equal prospective issuance time.
    public let validationTime: EpochSeconds

    /// Creates a complete independent expectation record.
    ///
    /// The initializer performs no Validation and derives nothing from an
    /// Artifact. The Host is responsible for retaining every argument before
    /// Validation and for supplying accurate explicit time without claiming a
    /// trusted clock. Validation remains non-consuming; future atomic
    /// Consumption and all Execution remain outside this package.
    public init(
        expectedRequirement: ConfirmationRequirement,
        expectedProspectiveAuthorization: ProspectiveAuthorizationBinding,
        expectedChallengeID: ConfirmationChallengeID,
        expectedConfirmationID: ConfirmationID,
        expectedChallengeBinding: ConfirmationChallengeBinding,
        expectedArtifactBinding: ConfirmationArtifactBinding,
        expectedPresentationEvidence: ConfirmationPresentationEvidence,
        expectedConfirmationAuthorityEvidence: ConfirmationAuthorityEvidence,
        expectedHostAuthorityDomain: HostAuthority,
        validationTime: EpochSeconds
    ) {
        representationVersion = .v1
        semanticVersion = .v1
        self.expectedRequirement = expectedRequirement
        self.expectedProspectiveAuthorization = expectedProspectiveAuthorization
        self.expectedChallengeID = expectedChallengeID
        self.expectedConfirmationID = expectedConfirmationID
        self.expectedChallengeBinding = expectedChallengeBinding
        self.expectedArtifactBinding = expectedArtifactBinding
        self.expectedPresentationEvidence = expectedPresentationEvidence
        self.expectedConfirmationAuthorityEvidence = expectedConfirmationAuthorityEvidence
        self.expectedHostAuthorityDomain = expectedHostAuthorityDomain
        self.validationTime = validationTime
    }
}

/// Transient evidence that one exact confirmation is eligible for issuance checks.
///
/// Eligibility is immutable, non-authoritative, non-consuming, and valid only
/// for the exact values it contains. It is not Authorization, contains no final
/// Consumption Binding, grants no Execution authority, and cannot bypass the
/// later independent issuance transition. Its only production constructor is
/// the pure ``validate`` transition.
public struct ConfirmedIssuanceEligibility: Sendable, Hashable {
    /// Closed Eligibility representation version.
    public let representationVersion: ConfirmedIssuanceEligibilityVersion
    /// Closed Phase 7 semantic version.
    public let semanticVersion: Phase7SemanticVersion
    /// Exact validated Confirmation Requirement.
    public let requirement: ConfirmationRequirement
    /// Exact validated prospective Authorization binding.
    public let prospectiveAuthorization: ProspectiveAuthorizationBinding
    /// Exact validated complete Challenge Binding.
    public let challengeBinding: ConfirmationChallengeBinding
    /// Exact validated complete affirmative Artifact Binding.
    public let artifactBinding: ConfirmationArtifactBinding
    /// Exact explicit Context validation time.
    public let validationTime: EpochSeconds

    private init(
        requirement: ConfirmationRequirement,
        prospectiveAuthorization: ProspectiveAuthorizationBinding,
        challengeBinding: ConfirmationChallengeBinding,
        artifactBinding: ConfirmationArtifactBinding,
        validationTime: EpochSeconds
    ) {
        representationVersion = .v1
        semanticVersion = .v1
        self.requirement = requirement
        self.prospectiveAuthorization = prospectiveAuthorization
        self.challengeBinding = challengeBinding
        self.artifactBinding = artifactBinding
        self.validationTime = validationTime
    }

    /// Purely validates one exact Confirmation and returns transient Eligibility.
    ///
    /// The Host supplies the exact controlled Challenge and Artifact, a Context
    /// retained independently before Validation, the genuine opaque boundary,
    /// and explicit validation time. The transition reconstructs no trust root
    /// from the Artifact, reads no clock, performs no I/O or persistence, makes
    /// no reservation, and neither consumes nor executes. Equal inputs always
    /// produce equal output. Success permits only the later independent issuance
    /// checks:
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
    public static func validate(
        challenge: ConfirmationChallenge,
        artifact: ConfirmationArtifact,
        context: ConfirmationValidationContext,
        hostCapabilityBoundary: HostCapabilityBoundary,
        validationTime: EpochSeconds
    ) throws -> Self {
        let challengeBinding = challenge.binding
        let artifactBinding = artifact.binding
        let prospective = challengeBinding.prospectiveAuthorization
        let frozen = prospective.frozenAuthorizationBinding
        let presentation = artifactBinding.presentationEvidence
        let authority = artifactBinding.confirmationAuthorityEvidence

        guard context.expectedHostAuthorityDomain.isBound(to: hostCapabilityBoundary),
            frozen.hostAuthority.isBound(to: hostCapabilityBoundary),
            context.expectedHostAuthorityDomain == frozen.hostAuthority,
            presentation.hostAuthorityDomain == frozen.hostAuthority,
            authority.hostAuthorityDomain == frozen.hostAuthority
        else {
            throw Phase7Failure.make(.hostAuthorityMismatch, field: .hostAuthority)
        }
        guard authority.role == .confirmationAuthority,
            authority.roleAuthority.role == .confirmationAuthority,
            authority.roleAuthority.entitlementCeiling == frozen.hostAuthority.scope
        else {
            throw Phase7Failure.make(
                .confirmationAuthorityMismatch,
                field: .confirmationAuthority
            )
        }

        let rederivedRequirement = try ConfirmationRequirement.derive(
            from: frozen.policyDecision
        )
        guard challengeBinding.requirement == rederivedRequirement else {
            throw Phase7Failure.make(.invalidRequirement, field: .requirement)
        }

        guard context.expectedRequirement == challengeBinding.requirement else {
            throw Phase7Failure.make(
                .independentExpectationMismatch,
                field: .requirement
            )
        }
        guard context.expectedProspectiveAuthorization == prospective else {
            throw Phase7Failure.make(
                .prospectiveAuthorizationMismatch,
                field: .prospectiveAuthorization
            )
        }
        guard context.expectedChallengeID == challengeBinding.challengeID else {
            throw Phase7Failure.make(.independentExpectationMismatch, field: .challenge)
        }
        guard context.expectedConfirmationID == artifactBinding.confirmationID else {
            throw Phase7Failure.make(.independentExpectationMismatch, field: .artifact)
        }
        guard context.expectedChallengeBinding == challengeBinding,
            artifactBinding.challengeBinding == challengeBinding
        else {
            throw Phase7Failure.make(.challengeMismatch, field: .challenge)
        }
        guard context.expectedArtifactBinding == artifactBinding else {
            throw Phase7Failure.make(.artifactMismatch, field: .artifact)
        }
        guard context.expectedPresentationEvidence == presentation else {
            throw Phase7Failure.make(.presentationMismatch, field: .presentation)
        }
        guard context.expectedConfirmationAuthorityEvidence == authority else {
            throw Phase7Failure.make(
                .independentExpectationMismatch,
                field: .confirmationAuthority
            )
        }

        guard presentation.challengeID == challengeBinding.challengeID,
            authority.challengeID == challengeBinding.challengeID
        else {
            throw Phase7Failure.make(.challengeMismatch, field: .challenge)
        }
        guard presentation.presentationFacts == challengeBinding.presentationFacts,
            authority.presentationEvidenceID == presentation.evidenceID
        else {
            throw Phase7Failure.make(.presentationMismatch, field: .presentation)
        }
        guard presentation.subjectID == frozen.subjectID,
            authority.subjectID == frozen.subjectID
        else {
            throw Phase7Failure.make(.subjectMismatch, field: .subject)
        }
        guard authority.tenantID == frozen.tenantID else {
            throw Phase7Failure.make(.tenantMismatch, field: .tenant)
        }
        guard authority.sessionBinding == frozen.sessionBinding else {
            throw Phase7Failure.make(.sessionMismatch, field: .session)
        }
        guard authority.delegationID == frozen.delegationID else {
            throw Phase7Failure.make(.delegationMismatch, field: .delegation)
        }
        guard artifactBinding.response == .affirmative,
            authority.response == .affirmative
        else {
            throw Phase7Failure.make(.invalidResponse, field: .response)
        }
        guard artifactBinding.confirmedAt == authority.confirmedAt else {
            throw Phase7Failure.make(.artifactMismatch, field: .artifact)
        }

        guard validationTime >= artifactBinding.confirmedAt else {
            throw Phase7Failure.make(.invalidTimeOrder, field: .confirmationLifetime)
        }
        guard validationTime < artifactBinding.confirmationExpiresAt else {
            throw Phase7Failure.make(.confirmationExpired, field: .confirmationLifetime)
        }
        guard context.validationTime == validationTime,
            validationTime == prospective.lifetime.issuedAt
        else {
            throw Phase7Failure.make(
                .prospectiveAuthorizationMismatch,
                field: .prospectiveAuthorization
            )
        }
        guard challengeBinding.challengeIssuedAt <= presentation.presentedAt,
            presentation.presentedAt <= artifactBinding.confirmedAt,
            artifactBinding.confirmedAt <= prospective.lifetime.issuedAt,
            authority.authorityIssuedAt <= artifactBinding.confirmedAt,
            artifactBinding.confirmedAt < challengeBinding.challengeExpiresAt,
            artifactBinding.confirmationExpiresAt <= authority.authorityExpiresAt,
            prospective.lifetime.expiresAt <= artifactBinding.confirmationExpiresAt
        else {
            throw Phase7Failure.make(.invalidTimeOrder, field: .confirmationLifetime)
        }
        _ = try Phase7TimeArithmetic.challengeDuration(
            issuedAt: challengeBinding.challengeIssuedAt.value,
            expiresAt: challengeBinding.challengeExpiresAt.value
        )
        _ = try Phase7TimeArithmetic.confirmationDuration(
            confirmedAt: artifactBinding.confirmedAt.value,
            expiresAt: artifactBinding.confirmationExpiresAt.value
        )

        let input = frozen.evaluationInput
        guard prospective.freshness.evaluationTime == input.evaluationTime,
            prospective.freshness.renewalGeneration == input.renewalGeneration,
            validationTime >= input.intent.validity.notBefore,
            validationTime < input.intent.validity.expiresAt,
            validationTime >= input.securityContext.validity.notBefore,
            validationTime < input.securityContext.validity.expiresAt,
            input.attestations.allSatisfy({
                validationTime >= $0.validity.notBefore
                    && validationTime < $0.validity.expiresAt
            })
        else {
            throw Phase7Failure.make(.freshnessInvalid, field: .freshness)
        }
        for obligation in frozen.policyDecision.obligations {
            guard case .maximumEvaluationAgeSeconds(let maximumAge) = obligation else {
                continue
            }
            guard maximumAge > 0,
                maximumAge <= PolicyLimits.maximumEvaluationAgeSeconds,
                validationTime >= prospective.freshness.evaluationTime,
                validationTime.value - prospective.freshness.evaluationTime.value <= maximumAge
            else {
                throw Phase7Failure.make(.freshnessInvalid, field: .freshness)
            }
        }

        let recomputedScope: AuthorizationScope
        do {
            recomputedScope = try AuthorizationChecks.effectiveScope(
                decision: frozen.policyDecision,
                input: input
            )
        } catch {
            throw Phase7Failure.make(.scopeMismatch, field: .capabilities)
        }
        guard recomputedScope == prospective.effectiveScope else {
            throw Phase7Failure.make(.scopeMismatch, field: .capabilities)
        }

        return Self(
            requirement: context.expectedRequirement,
            prospectiveAuthorization: context.expectedProspectiveAuthorization,
            challengeBinding: context.expectedChallengeBinding,
            artifactBinding: context.expectedArtifactBinding,
            validationTime: context.validationTime
        )
    }
}
