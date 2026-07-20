/// Exact immutable human-confirmation evidence attached to a Phase 7 Authorization.
///
/// Only ``Phase7Authorization/construct(eligibility:hostCapabilityBoundary:id:replayID:consumptionID:generation:decision:evaluationInput:registrySnapshot:policySnapshot:issuedAt:lifetimeRequest:)``
/// constructs this controlled value. It is evidence, not authority by itself,
/// performs no Validation or Consumption, and grants no Execution capability.
public struct Phase7AuthorizationExtension: Sendable, Hashable {
    /// Closed Extension representation version.
    public let representationVersion: Phase7AuthorizationExtensionVersion
    /// Exact satisfied Confirmation Requirement.
    public let requirement: ConfirmationRequirement
    /// Exact complete Challenge Binding validated for issuance.
    public let challengeBinding: ConfirmationChallengeBinding
    /// Exact complete affirmative Artifact Binding validated for issuance.
    public let artifactBinding: ConfirmationArtifactBinding

    fileprivate init(
        requirement: ConfirmationRequirement,
        challengeBinding: ConfirmationChallengeBinding,
        artifactBinding: ConfirmationArtifactBinding
    ) {
        representationVersion = .v1
        self.requirement = requirement
        self.challengeBinding = challengeBinding
        self.artifactBinding = artifactBinding
    }
}

/// Immutable Phase 7 Authorization evidence for one exactly confirmed operation.
///
/// This value is distinct from Phase 6 `Authorization`. It contains no final
/// Phase 7 Consumption Binding, performs no Validation or Consumption, and is
/// never Execution authority. The Host must later construct and validate the
/// final binding and atomically consume that exact binding before any Execution.
public struct Phase7Authorization: Sendable, Hashable {
    /// Exact replay scope reconstructed from prospective values.
    public struct ReplayScope: Sendable, Hashable {
        /// Exact Phase 7 Authorization identity.
        public let authorizationID: Phase7AuthorizationID
        /// Exact authenticated subject.
        public let subjectID: SubjectID
        /// Exact tenant boundary.
        public let tenantID: TenantID
        /// Exact session or session-independent state.
        public let sessionBinding: SecuritySessionBinding
        /// Exact optional delegation identity.
        public let delegationID: DelegationID?
        /// Exact canonical request associated with future Consumption.
        public let canonicalRequest: CanonicalRequest

        fileprivate init(
            authorizationID: Phase7AuthorizationID,
            binding: AuthorizationBinding
        ) {
            self.authorizationID = authorizationID
            subjectID = binding.subjectID
            tenantID = binding.tenantID
            sessionBinding = binding.sessionBinding
            delegationID = binding.delegationID
            canonicalRequest = binding.canonicalRequest
        }
    }

    /// Replay correlation and the declarative future Host Consumption contract.
    public struct Replay: Sendable, Hashable {
        /// Exact replay correlation identity.
        public let replayID: Phase7ReplayID
        /// Exact future Consumption correlation identity.
        public let consumptionID: Phase7ConsumptionID
        /// Exact complete replay scope.
        public let scope: ReplayScope
        /// Mandatory Host-owned atomic single-use contract.
        public let consumptionContract: Phase7ConsumptionContract

        fileprivate init(
            replayID: Phase7ReplayID,
            consumptionID: Phase7ConsumptionID,
            scope: ReplayScope
        ) {
            self.replayID = replayID
            self.consumptionID = consumptionID
            self.scope = scope
            consumptionContract = .atomicSingleUseRequired
        }
    }

    /// Closed Phase 7 Authorization representation version.
    public let representationVersion: Phase7AuthorizationVersion
    /// Closed Phase 7 semantic version.
    public let semanticVersion: Phase7SemanticVersion
    /// Exact prospective Authorization identity.
    public let id: Phase7AuthorizationID
    /// Exact positive Intent-renewal-bound generation.
    public let generation: AuthorizationGeneration
    /// Complete unchanged frozen Phase 1–6 Authorization Binding.
    public let binding: AuthorizationBinding
    /// Exact recomputed intersection-only scope.
    public let scope: AuthorizationScope
    /// Exact inclusive-issue, exclusive-expiry lifetime.
    public let lifetime: AuthorizationLifetime
    /// Exact evaluation time and renewal facts.
    public let freshness: AuthorizationFreshness
    /// Exact replay identity, Consumption identity, scope, and Host contract.
    public let replay: Replay
    /// Exact validated human-confirmation extension.
    public let confirmation: Phase7AuthorizationExtension

    private init(
        id: Phase7AuthorizationID,
        generation: AuthorizationGeneration,
        binding: AuthorizationBinding,
        scope: AuthorizationScope,
        lifetime: AuthorizationLifetime,
        freshness: AuthorizationFreshness,
        replay: Replay,
        confirmation: Phase7AuthorizationExtension
    ) {
        representationVersion = .v1
        semanticVersion = .v1
        self.id = id
        self.generation = generation
        self.binding = binding
        self.scope = scope
        self.lifetime = lifetime
        self.freshness = freshness
        self.replay = replay
        self.confirmation = confirmation
    }

    /// Constructs one exact Phase 7 Authorization after confirmed Eligibility.
    ///
    /// Every original issuance input is supplied independently. The transition
    /// reuses the frozen Phase 6 checks, re-evaluates policy, satisfies only the
    /// exact Confirmation Requirement, enforces every other obligation, and
    /// recomputes scope. It reads no clock, performs no I/O, Validation,
    /// reservation, Consumption, or Execution, and returns no partial artifact.
    /// Eligibility is accepted only from the controlled S10 validator because
    /// that type has no caller-accessible constructor.
    ///
    /// ```text
    /// 1. freeze input; 2. evaluate Policy; 3. derive Requirement;
    /// 4. construct prospective binding; 5. derive Presentation Facts;
    /// 6. construct Challenge; 7. present and collect an explicit response;
    /// 8. construct affirmative Artifact; 9. validate to Eligibility;
    /// 10. repeat frozen issuance checks; 11. construct Phase 7 Authorization;
    /// 12. construct final Consumption binding; 13. validate Authorization;
    /// 14. Host atomically consumes once; 15. Host may then execute.
    /// ```
    public static func construct(
        eligibility: ConfirmedIssuanceEligibility,
        hostCapabilityBoundary: HostCapabilityBoundary,
        id: Phase7AuthorizationID,
        replayID: Phase7ReplayID,
        consumptionID: Phase7ConsumptionID,
        generation: UInt64,
        decision: PolicyDecision,
        evaluationInput: EvaluationInput,
        registrySnapshot: ToolRegistrySnapshot,
        policySnapshot: PolicySnapshot,
        issuedAt: EpochSeconds,
        lifetimeRequest: AuthorizationLifetimeRequest
    ) throws -> Self {
        do {
            try AuthorizationChecks.validateIssuanceHostBoundary(
                evaluationInput: evaluationInput,
                policySnapshot: policySnapshot,
                hostCapabilityBoundary: hostCapabilityBoundary
            )

            let requirement = try ConfirmationRequirement.derive(from: decision)
            guard eligibility.requirement == requirement,
                eligibility.challengeBinding.requirement == requirement
            else {
                throw Phase7Failure.make(.invalidRequirement, field: .requirement)
            }

            try AuthorizationChecks.validateDecisionEvaluationInput(
                decision: decision,
                evaluationInput: evaluationInput
            )
            try AuthorizationChecks.validatePolicyBinding(
                decision: decision,
                snapshot: policySnapshot,
                hostCapabilityBoundary: hostCapabilityBoundary
            )
            try AuthorizationChecks.validateRegistryBinding(
                input: evaluationInput,
                snapshot: registrySnapshot
            )
            try AuthorizationChecks.validateIdentityBinding(evaluationInput)

            let exactGeneration = try AuthorizationGeneration(generation)
            try AuthorizationChecks.validateGeneration(
                exactGeneration,
                input: evaluationInput
            )
            let scope = try AuthorizationChecks.effectiveScope(
                decision: decision,
                input: evaluationInput
            )
            let lifetime = try AuthorizationChecks.authorizationLifetime(
                request: lifetimeRequest,
                input: evaluationInput,
                issuedAt: issuedAt
            )
            let remainingObligations = decision.obligations.filter {
                if case .requireConfirmation = $0 { return false }
                return true
            }
            try AuthorizationChecks.validateObligations(
                remainingObligations,
                input: evaluationInput,
                issuedAt: issuedAt
            )
            let binding = AuthorizationBinding(
                policyDecision: decision,
                evaluationInput: evaluationInput,
                registrySnapshot: registrySnapshot,
                policySnapshot: policySnapshot
            )
            let freshness = AuthorizationFreshness(
                evaluationTime: evaluationInput.evaluationTime,
                renewalGeneration: evaluationInput.renewalGeneration
            )

            try validateEligibilityContinuity(
                eligibility,
                hostCapabilityBoundary: hostCapabilityBoundary,
                id: id,
                replayID: replayID,
                consumptionID: consumptionID,
                generation: exactGeneration,
                binding: binding,
                scope: scope,
                lifetime: lifetime,
                freshness: freshness,
                issuedAt: issuedAt
            )

            let replay = Replay(
                replayID: replayID,
                consumptionID: consumptionID,
                scope: ReplayScope(authorizationID: id, binding: binding)
            )
            let confirmation = Phase7AuthorizationExtension(
                requirement: requirement,
                challengeBinding: eligibility.challengeBinding,
                artifactBinding: eligibility.artifactBinding
            )
            return Self(
                id: id,
                generation: exactGeneration,
                binding: binding,
                scope: scope,
                lifetime: lifetime,
                freshness: freshness,
                replay: replay,
                confirmation: confirmation
            )
        } catch let failure as Phase7Failure {
            throw failure
        } catch let error as AuthorizationError {
            throw map(error)
        } catch {
            throw Phase7Failure.make(
                .prospectiveAuthorizationMismatch,
                field: .prospectiveAuthorization
            )
        }
    }

    private static func validateEligibilityContinuity(
        _ eligibility: ConfirmedIssuanceEligibility,
        hostCapabilityBoundary: HostCapabilityBoundary,
        id: Phase7AuthorizationID,
        replayID: Phase7ReplayID,
        consumptionID: Phase7ConsumptionID,
        generation: AuthorizationGeneration,
        binding: AuthorizationBinding,
        scope: AuthorizationScope,
        lifetime: AuthorizationLifetime,
        freshness: AuthorizationFreshness,
        issuedAt: EpochSeconds
    ) throws {
        let prospective = eligibility.prospectiveAuthorization
        guard prospective.authorizationID == id,
            prospective.authorizationVersion == .v1,
            prospective.authorizationGeneration == generation,
            prospective.frozenAuthorizationBinding == binding,
            prospective.effectiveScope == scope,
            prospective.lifetime == lifetime,
            prospective.freshness == freshness,
            prospective.replayID == replayID,
            prospective.consumptionID == consumptionID,
            prospective.consumptionContract == .atomicSingleUseRequired,
            eligibility.validationTime == issuedAt
        else {
            throw Phase7Failure.make(
                .prospectiveAuthorizationMismatch,
                field: .prospectiveAuthorization
            )
        }

        let challenge = eligibility.challengeBinding
        let artifact = eligibility.artifactBinding
        let presentation = artifact.presentationEvidence
        let authority = artifact.confirmationAuthorityEvidence
        guard challenge.prospectiveAuthorization == prospective,
            artifact.challengeBinding == challenge,
            presentation.challengeID == challenge.challengeID,
            authority.challengeID == challenge.challengeID
        else {
            throw Phase7Failure.make(.challengeMismatch, field: .challenge)
        }
        guard artifact.response == .affirmative,
            authority.response == .affirmative
        else {
            throw Phase7Failure.make(.invalidResponse, field: .response)
        }
        guard artifact.confirmedAt == authority.confirmedAt,
            presentation.presentationFacts == challenge.presentationFacts,
            authority.presentationEvidenceID == presentation.evidenceID
        else {
            throw Phase7Failure.make(.artifactMismatch, field: .artifact)
        }

        guard binding.hostAuthority.isBound(to: hostCapabilityBoundary),
            presentation.hostAuthorityDomain == binding.hostAuthority,
            authority.hostAuthorityDomain == binding.hostAuthority
        else {
            throw Phase7Failure.make(.hostAuthorityMismatch, field: .hostAuthority)
        }
        guard presentation.subjectID == binding.subjectID,
            authority.subjectID == binding.subjectID
        else {
            throw Phase7Failure.make(.subjectMismatch, field: .subject)
        }
        guard authority.tenantID == binding.tenantID else {
            throw Phase7Failure.make(.tenantMismatch, field: .tenant)
        }
        guard authority.sessionBinding == binding.sessionBinding else {
            throw Phase7Failure.make(.sessionMismatch, field: .session)
        }
        guard authority.delegationID == binding.delegationID else {
            throw Phase7Failure.make(.delegationMismatch, field: .delegation)
        }

        guard challenge.challengeIssuedAt <= presentation.presentedAt,
            presentation.presentedAt <= artifact.confirmedAt,
            artifact.confirmedAt <= issuedAt,
            issuedAt < lifetime.expiresAt,
            lifetime.expiresAt <= artifact.confirmationExpiresAt,
            authority.authorityIssuedAt <= artifact.confirmedAt,
            artifact.confirmedAt < authority.authorityExpiresAt,
            artifact.confirmationExpiresAt <= authority.authorityExpiresAt
        else {
            throw Phase7Failure.make(.invalidTimeOrder, field: .authorizationLifetime)
        }
        guard issuedAt >= binding.evaluationInput.intent.validity.notBefore,
            issuedAt < binding.evaluationInput.intent.validity.expiresAt,
            issuedAt >= binding.evaluationInput.securityContext.validity.notBefore,
            issuedAt < binding.evaluationInput.securityContext.validity.expiresAt,
            binding.evaluationInput.attestations.allSatisfy({
                issuedAt >= $0.validity.notBefore && issuedAt < $0.validity.expiresAt
            })
        else {
            throw Phase7Failure.make(.freshnessInvalid, field: .freshness)
        }
    }

    private static func map(_ error: AuthorizationError) -> Phase7Failure {
        switch error.reason {
        case .hostAuthorityMismatch:
            return .make(.hostAuthorityMismatch, field: .hostAuthority)
        case .subjectMismatch:
            return .make(.subjectMismatch, field: .subject)
        case .tenantMismatch:
            return .make(.tenantMismatch, field: .tenant)
        case .sessionMismatch:
            return .make(.sessionMismatch, field: .session)
        case .delegationMismatch:
            return .make(.delegationMismatch, field: .delegation)
        case .policyMismatch:
            return .make(.policyMismatch, field: .policy)
        case .capabilityMismatch:
            return .make(.scopeMismatch, field: .capabilities)
        case .resourceMismatch:
            return .make(.scopeMismatch, field: .resources)
        case .futureAuthorization, .invalidLifetime:
            return .make(.invalidTimeOrder, field: .authorizationLifetime)
        case .lifetimeLimitExceeded:
            return .limitExceeded(
                field: .authorizationLifetime,
                limit: AuthorizationLimits.maximumLifetimeSeconds
            )
        case .evaluationTooOld:
            return .make(.freshnessInvalid, field: .freshness)
        case .obligationUnsatisfied:
            return .make(.obligationUnsatisfied, field: .policy)
        default:
            return .make(
                .prospectiveAuthorizationMismatch,
                field: .prospectiveAuthorization
            )
        }
    }
}
