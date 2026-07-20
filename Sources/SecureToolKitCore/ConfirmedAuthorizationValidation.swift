/// Closed outcome of pure Phase 7 Authorization Validation.
public enum Phase7AuthorizationValidationOutcome: Sendable, Hashable {
    /// Complete pure Validation succeeded.
    case successful
    /// Validation failed closed with one privacy-safe failure.
    case failed
}

/// Independently retained Host expectations for pure Phase 7 Authorization Validation.
///
/// This immutable value grants no authority. The Host must retain every value
/// independently before Validation; copying expectations from the submitted
/// Authorization or final binding is non-conforming. Validation time and the
/// genuine opaque Host boundary are supplied separately. No expected final
/// binding is accepted because the validator reconstructs it independently.
public struct Phase7AuthorizationValidationContext: Sendable, Hashable {
    /// Closed Context representation version.
    public let representationVersion: Phase7AuthorizationValidationContextVersion
    /// Closed Phase 7 semantic version.
    public let semanticVersion: Phase7SemanticVersion
    /// Complete independently retained frozen Phase 6 expectations.
    public let frozenContext: AuthorizationValidationContext
    /// Exact expected Phase 7 Authorization version.
    public let expectedAuthorizationVersion: Phase7AuthorizationVersion
    /// Exact independently retained Confirmation Requirement.
    public let expectedRequirement: ConfirmationRequirement
    /// Exact independently retained Challenge identity.
    public let expectedChallengeID: ConfirmationChallengeID
    /// Exact independently retained Confirmation identity.
    public let expectedConfirmationID: ConfirmationID
    /// Exact independently retained complete Challenge Binding.
    public let expectedChallengeBinding: ConfirmationChallengeBinding
    /// Exact independently retained complete Artifact Binding.
    public let expectedArtifactBinding: ConfirmationArtifactBinding
    /// Exact independently retained Presentation Evidence.
    public let expectedPresentationEvidence: ConfirmationPresentationEvidence
    /// Exact independently retained Confirmation Authority Evidence.
    public let expectedConfirmationAuthorityEvidence: ConfirmationAuthorityEvidence
    /// Exact independently retained opaque Host authority domain.
    public let expectedHostAuthorityDomain: HostAuthority

    /// Creates non-authoritative expectations without inspecting an artifact.
    public init(
        frozenContext: AuthorizationValidationContext,
        expectedRequirement: ConfirmationRequirement,
        expectedChallengeID: ConfirmationChallengeID,
        expectedConfirmationID: ConfirmationID,
        expectedChallengeBinding: ConfirmationChallengeBinding,
        expectedArtifactBinding: ConfirmationArtifactBinding,
        expectedPresentationEvidence: ConfirmationPresentationEvidence,
        expectedConfirmationAuthorityEvidence: ConfirmationAuthorityEvidence,
        expectedHostAuthorityDomain: HostAuthority
    ) {
        representationVersion = .v1
        semanticVersion = .v1
        self.frozenContext = frozenContext
        expectedAuthorizationVersion = .v1
        self.expectedRequirement = expectedRequirement
        self.expectedChallengeID = expectedChallengeID
        self.expectedConfirmationID = expectedConfirmationID
        self.expectedChallengeBinding = expectedChallengeBinding
        self.expectedArtifactBinding = expectedArtifactBinding
        self.expectedPresentationEvidence = expectedPresentationEvidence
        self.expectedConfirmationAuthorityEvidence = expectedConfirmationAuthorityEvidence
        self.expectedHostAuthorityDomain = expectedHostAuthorityDomain
    }
}

/// Controlled evidence that one exact Phase 7 Authorization validated purely.
///
/// A Reference is not Authorization, Consumption, replay prevention, or
/// permission to execute. The Host must still atomically consume its complete
/// binding before any protected side effect.
public struct Phase7AuthorizationReference: Sendable, Hashable {
    /// Closed Reference representation version.
    public let representationVersion: Phase7AuthorizationReferenceVersion
    /// Exact validated Authorization identity.
    public let authorizationID: Phase7AuthorizationID
    /// Exact validated Authorization version.
    public let authorizationVersion: Phase7AuthorizationVersion
    /// Exact validated Authorization generation.
    public let authorizationGeneration: AuthorizationGeneration
    /// Explicit Host-supplied Validation time.
    public let validatedAt: EpochSeconds
    /// Exact independently reconstructed final Consumption Binding.
    public let consumptionBinding: Phase7AuthorizationConsumptionBinding
    /// Mandatory future Host atomic single-use contract.
    public let consumptionContract: Phase7ConsumptionContract

    fileprivate init(
        authorization: Phase7Authorization,
        validatedAt: EpochSeconds,
        consumptionBinding: Phase7AuthorizationConsumptionBinding
    ) {
        representationVersion = .v1
        authorizationID = authorization.id
        authorizationVersion = authorization.representationVersion
        authorizationGeneration = authorization.generation
        self.validatedAt = validatedAt
        self.consumptionBinding = consumptionBinding
        consumptionContract = .atomicSingleUseRequired
    }
}

/// Mutually exclusive controlled result of pure Phase 7 Authorization Validation.
///
/// Validation is deterministic and non-consuming. Success carries exactly one
/// Reference; failure carries exactly one privacy-safe failure. This result
/// performs no I/O, reservation, Consumption, or Execution.
public struct Phase7AuthorizationValidationResult: Sendable, Hashable {
    /// Closed Validation Result representation version.
    public let representationVersion: Phase7AuthorizationValidationResultVersion
    /// Exact mutually exclusive success or failure outcome.
    public let outcome: Phase7AuthorizationValidationOutcome
    /// Present exactly once on success and absent on failure.
    public let reference: Phase7AuthorizationReference?
    /// Present exactly once on failure and absent on success.
    public let failure: Phase7Failure?

    private init(reference: Phase7AuthorizationReference?, failure: Phase7Failure?) {
        representationVersion = .v1
        outcome = reference == nil ? .failed : .successful
        self.reference = reference
        self.failure = failure
    }

    fileprivate static func success(_ reference: Phase7AuthorizationReference) -> Self {
        Self(reference: reference, failure: nil)
    }

    fileprivate static func failed(_ failure: Phase7Failure) -> Self {
        Self(reference: nil, failure: failure)
    }
}

/// Pure exact Validation of a Phase 7 Authorization and submitted final binding.
public enum Phase7AuthorizationValidator: Sendable {
    /// Validates without mutation, ambient time, I/O, reservation, Consumption, or Execution.
    ///
    /// The Host supplies independently retained expectations, its genuine opaque
    /// boundary, and explicit time. Equal inputs always return equal results.
    /// A successful result remains only evidence for future Host-owned atomic
    /// Consumption; it grants no executable authority.
    public static func validate(
        authorization: Phase7Authorization,
        submittedConsumptionBinding: Phase7AuthorizationConsumptionBinding,
        context: Phase7AuthorizationValidationContext,
        hostCapabilityBoundary: HostCapabilityBoundary,
        validationTime: EpochSeconds
    ) -> Phase7AuthorizationValidationResult {
        do {
            let binding = authorization.binding
            let frozen = context.frozenContext

            guard authorization.representationVersion == .v1,
                authorization.representationVersion == context.expectedAuthorizationVersion
            else {
                throw Phase7Failure.make(
                    .unsupportedRepresentationVersion, field: .representationVersion)
            }
            guard authorization.semanticVersion == .v1, context.semanticVersion == .v1 else {
                throw Phase7Failure.make(.unsupportedSemanticVersion, field: .semanticVersion)
            }
            guard context.expectedHostAuthorityDomain.isBound(to: hostCapabilityBoundary),
                binding.hostAuthority.isBound(to: hostCapabilityBoundary),
                context.expectedHostAuthorityDomain == binding.hostAuthority
            else {
                throw Phase7Failure.make(.hostAuthorityMismatch, field: .hostAuthority)
            }

            try AuthorizationChecks.validateIssuanceHostBoundary(
                evaluationInput: binding.evaluationInput,
                policySnapshot: binding.policySnapshot,
                hostCapabilityBoundary: hostCapabilityBoundary
            )
            guard authorization.id.rawValue == frozen.authorizationID.rawValue else {
                throw Phase7Failure.make(.independentExpectationMismatch, field: .identifier)
            }
            guard frozen.version == .v1, authorization.generation == frozen.generation else {
                throw Phase7Failure.make(
                    .independentExpectationMismatch, field: .validationContext)
            }
            guard binding.policyDecision == frozen.policyDecision,
                binding.evaluationInput == frozen.evaluationInput,
                binding.canonicalRequest == frozen.canonicalRequest,
                binding.toolDefinition == frozen.toolDefinition,
                binding.registrySnapshot == frozen.registrySnapshot,
                binding.policySnapshot == frozen.policySnapshot,
                binding.subjectID == frozen.subjectID,
                binding.tenantID == frozen.tenantID,
                binding.sessionBinding == frozen.sessionBinding,
                binding.delegationID == frozen.delegationID
            else {
                throw Phase7Failure.make(
                    .independentExpectationMismatch, field: .validationContext)
            }

            try AuthorizationChecks.validateDecisionEvaluationInput(
                decision: binding.policyDecision,
                evaluationInput: binding.evaluationInput
            )
            try AuthorizationChecks.validatePolicyBinding(
                decision: binding.policyDecision,
                snapshot: binding.policySnapshot,
                hostCapabilityBoundary: hostCapabilityBoundary
            )
            try AuthorizationChecks.validateRegistryBinding(
                input: binding.evaluationInput,
                snapshot: binding.registrySnapshot
            )
            try AuthorizationChecks.validateIdentityBinding(binding.evaluationInput)
            try AuthorizationChecks.validateGeneration(
                authorization.generation, input: binding.evaluationInput)

            let recomputedScope = try AuthorizationChecks.effectiveScope(
                decision: binding.policyDecision, input: binding.evaluationInput)
            guard authorization.scope == recomputedScope,
                authorization.scope.capabilities == frozen.scope.capabilities,
                authorization.scope.resources == frozen.scope.resources
            else { throw Phase7Failure.make(.scopeMismatch, field: .capabilities) }

            let recomputedLifetime = try AuthorizationChecks.authorizationLifetime(
                request: AuthorizationLifetimeRequest(
                    expiresAt: frozen.lifetime.expiresAt,
                    maximumLifetimeSeconds: frozen.lifetime.maximumLifetimeSeconds
                ),
                input: binding.evaluationInput,
                issuedAt: frozen.lifetime.issuedAt
            )
            guard authorization.lifetime == recomputedLifetime else {
                throw Phase7Failure.make(.invalidTimeOrder, field: .authorizationLifetime)
            }
            let obligations = binding.policyDecision.obligations.filter {
                if case .requireConfirmation = $0 { return false }
                return true
            }
            try AuthorizationChecks.validateObligations(
                obligations, input: binding.evaluationInput,
                issuedAt: authorization.lifetime.issuedAt)

            let requirement = try ConfirmationRequirement.derive(from: binding.policyDecision)
            guard requirement == context.expectedRequirement,
                authorization.confirmation.requirement == requirement
            else { throw Phase7Failure.make(.invalidRequirement, field: .requirement) }
            let challenge = authorization.confirmation.challengeBinding
            let artifact = authorization.confirmation.artifactBinding
            guard challenge.challengeID == context.expectedChallengeID,
                challenge == context.expectedChallengeBinding
            else { throw Phase7Failure.make(.challengeMismatch, field: .challenge) }
            guard artifact.confirmationID == context.expectedConfirmationID,
                artifact == context.expectedArtifactBinding
            else { throw Phase7Failure.make(.artifactMismatch, field: .artifact) }
            guard artifact.presentationEvidence == context.expectedPresentationEvidence else {
                throw Phase7Failure.make(.presentationMismatch, field: .presentation)
            }
            guard
                artifact.confirmationAuthorityEvidence
                    == context.expectedConfirmationAuthorityEvidence
            else {
                throw Phase7Failure.make(
                    .independentExpectationMismatch, field: .confirmationAuthority)
            }
            guard artifact.response == .affirmative,
                artifact.confirmationAuthorityEvidence.response == .affirmative
            else { throw Phase7Failure.make(.invalidResponse, field: .response) }
            guard artifact.presentationEvidence.subjectID == binding.subjectID,
                artifact.confirmationAuthorityEvidence.subjectID == binding.subjectID
            else { throw Phase7Failure.make(.subjectMismatch, field: .subject) }
            guard artifact.confirmationAuthorityEvidence.tenantID == binding.tenantID else {
                throw Phase7Failure.make(.tenantMismatch, field: .tenant)
            }
            guard artifact.confirmationAuthorityEvidence.sessionBinding == binding.sessionBinding
            else {
                throw Phase7Failure.make(.sessionMismatch, field: .session)
            }
            guard artifact.confirmationAuthorityEvidence.delegationID == binding.delegationID else {
                throw Phase7Failure.make(.delegationMismatch, field: .delegation)
            }

            guard validationTime >= authorization.lifetime.issuedAt else {
                throw Phase7Failure.make(.invalidTimeOrder, field: .authorizationLifetime)
            }
            guard validationTime < authorization.lifetime.expiresAt else {
                throw Phase7Failure.make(.confirmationExpired, field: .authorizationLifetime)
            }
            guard validationTime >= artifact.confirmedAt,
                validationTime < artifact.confirmationExpiresAt,
                validationTime < artifact.confirmationAuthorityEvidence.authorityExpiresAt
            else { throw Phase7Failure.make(.confirmationExpired, field: .confirmationLifetime) }
            guard authorization.freshness.evaluationTime == binding.evaluationInput.evaluationTime,
                authorization.freshness.renewalGeneration
                    == binding.evaluationInput.renewalGeneration
            else { throw Phase7Failure.make(.freshnessInvalid, field: .freshness) }

            let prospective = context.expectedChallengeBinding.prospectiveAuthorization
            guard prospective.authorizationID == authorization.id,
                prospective.authorizationGeneration == authorization.generation,
                prospective.frozenAuthorizationBinding == binding,
                prospective.effectiveScope == authorization.scope,
                prospective.lifetime == authorization.lifetime,
                prospective.freshness == authorization.freshness,
                prospective.replayID == authorization.replay.replayID,
                prospective.consumptionID == authorization.replay.consumptionID,
                authorization.replay.scope.authorizationID == authorization.id,
                authorization.replay.scope.subjectID == binding.subjectID,
                authorization.replay.scope.tenantID == binding.tenantID,
                authorization.replay.scope.sessionBinding == binding.sessionBinding,
                authorization.replay.scope.delegationID == binding.delegationID,
                authorization.replay.scope.canonicalRequest == binding.canonicalRequest,
                authorization.replay.consumptionContract == .atomicSingleUseRequired
            else {
                throw Phase7Failure.make(
                    .prospectiveAuthorizationMismatch, field: .prospectiveAuthorization)
            }

            let reconstructed = try Phase7IssuanceOutput.construct(
                authorization: authorization,
                prospectiveAuthorization: prospective,
                frozenAuthorizationBinding: binding,
                requirement: context.expectedRequirement,
                challengeBinding: context.expectedChallengeBinding,
                artifactBinding: context.expectedArtifactBinding,
                replayID: prospective.replayID,
                consumptionID: prospective.consumptionID,
                hostCapabilityBoundary: hostCapabilityBoundary
            ).consumptionBinding
            guard reconstructed == submittedConsumptionBinding else {
                throw Phase7Failure.make(
                    .consumptionBindingMismatch, field: .consumptionBinding)
            }

            let reference = Phase7AuthorizationReference(
                authorization: authorization,
                validatedAt: validationTime,
                consumptionBinding: reconstructed
            )
            return .success(reference)
        } catch let failure as Phase7Failure {
            return .failed(failure)
        } catch let error as AuthorizationError {
            return .failed(map(error))
        } catch {
            return .failed(.make(.requiredFacilityUnavailable, field: .validationContext))
        }
    }

    private static func map(_ error: AuthorizationError) -> Phase7Failure {
        switch error.reason {
        case .hostAuthorityMismatch: return .make(.hostAuthorityMismatch, field: .hostAuthority)
        case .subjectMismatch: return .make(.subjectMismatch, field: .subject)
        case .tenantMismatch: return .make(.tenantMismatch, field: .tenant)
        case .sessionMismatch: return .make(.sessionMismatch, field: .session)
        case .delegationMismatch: return .make(.delegationMismatch, field: .delegation)
        case .policyMismatch: return .make(.policyMismatch, field: .policy)
        case .capabilityMismatch: return .make(.scopeMismatch, field: .capabilities)
        case .resourceMismatch: return .make(.scopeMismatch, field: .resources)
        case .evaluationTooOld: return .make(.freshnessInvalid, field: .freshness)
        case .obligationUnsatisfied: return .make(.obligationUnsatisfied, field: .policy)
        case .futureAuthorization, .invalidLifetime, .expiredAuthorization:
            return .make(.invalidTimeOrder, field: .authorizationLifetime)
        case .lifetimeLimitExceeded:
            return .limitExceeded(
                field: .authorizationLifetime, limit: AuthorizationLimits.maximumLifetimeSeconds)
        default:
            return .make(.independentExpectationMismatch, field: .validationContext)
        }
    }
}
