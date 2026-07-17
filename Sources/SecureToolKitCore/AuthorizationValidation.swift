/// Exact non-authoritative expectations supplied by a host for validation.
///
/// Constructing this value grants no authority. Validation compares every
/// field exactly and reads no ambient state or clock.
public struct AuthorizationValidationContext: Sendable, Hashable {
    /// Independently expected authorization artifact identity.
    public let authorizationID: AuthorizationID
    /// Expected artifact version.
    public let version: AuthorizationVersion
    /// Expected renewal-bound generation.
    public let generation: AuthorizationGeneration
    /// Expected exact policy decision.
    public let policyDecision: PolicyDecision
    /// Expected exact evaluation input.
    public let evaluationInput: EvaluationInput
    /// Expected exact canonical request.
    public let canonicalRequest: CanonicalRequest
    /// Expected exact tool definition.
    public let toolDefinition: ToolDefinition
    /// Expected complete registry snapshot.
    public let registrySnapshot: ToolRegistrySnapshot
    /// Expected complete policy snapshot.
    public let policySnapshot: PolicySnapshot
    /// Expected authenticated subject.
    public let subjectID: SubjectID
    /// Expected tenant boundary.
    public let tenantID: TenantID
    /// Expected session binding.
    public let sessionBinding: SecuritySessionBinding
    /// Expected optional delegation identity.
    public let delegationID: DelegationID?
    /// Expected effective intersection-only scope.
    public let scope: AuthorizationScopeClaim
    /// Expected exact lifetime facts.
    public let lifetime: AuthorizationLifetimeExpectation
    /// Expected replay identity.
    public let replayID: AuthorizationReplayID
    /// Expected future consumption identity.
    public let consumptionID: AuthorizationConsumptionID

    /// Creates an exact set of host expectations without validating an artifact.
    public init(
        authorizationID: AuthorizationID,
        version: AuthorizationVersion,
        generation: AuthorizationGeneration,
        policyDecision: PolicyDecision,
        evaluationInput: EvaluationInput,
        canonicalRequest: CanonicalRequest,
        toolDefinition: ToolDefinition,
        registrySnapshot: ToolRegistrySnapshot,
        policySnapshot: PolicySnapshot,
        subjectID: SubjectID,
        tenantID: TenantID,
        sessionBinding: SecuritySessionBinding,
        delegationID: DelegationID?,
        scope: AuthorizationScopeClaim,
        lifetime: AuthorizationLifetimeExpectation,
        replayID: AuthorizationReplayID,
        consumptionID: AuthorizationConsumptionID
    ) {
        self.authorizationID = authorizationID
        self.version = version
        self.generation = generation
        self.policyDecision = policyDecision
        self.evaluationInput = evaluationInput
        self.canonicalRequest = canonicalRequest
        self.toolDefinition = toolDefinition
        self.registrySnapshot = registrySnapshot
        self.policySnapshot = policySnapshot
        self.subjectID = subjectID
        self.tenantID = tenantID
        self.sessionBinding = sessionBinding
        self.delegationID = delegationID
        self.scope = scope
        self.lifetime = lifetime
        self.replayID = replayID
        self.consumptionID = consumptionID
    }
}

/// Safe reference returned only after complete authorization validation.
///
/// A reference is evidence of structural validation at an explicit time. It is
/// not a consumption record and cannot execute anything.
public struct AuthorizationReference: Sendable, Hashable {
    /// Validated artifact identity.
    public let authorizationID: AuthorizationID
    /// Validated artifact version.
    public let version: AuthorizationVersion
    /// Validated renewal-bound generation.
    public let generation: AuthorizationGeneration
    /// Validated replay identity.
    public let replayID: AuthorizationReplayID
    /// Validated future consumption identity.
    public let consumptionID: AuthorizationConsumptionID

    fileprivate init(authorization: Authorization) {
        authorizationID = authorization.id
        version = authorization.version
        generation = authorization.generation
        replayID = authorization.replay.replayID
        consumptionID = authorization.replay.consumptionID
    }
}

/// Controlled result of exact structural validation.
///
/// This result does not consume, persist, confirm, or execute. A future host
/// integration must satisfy the returned atomic single-use contract separately.
public struct AuthorizationValidationResult: Sendable, Hashable {
    /// Safe validated reference to the artifact.
    public let reference: AuthorizationReference
    /// Explicit host-supplied time used for validation.
    public let validatedAt: EpochSeconds
    /// Requirement the host must separately enforce before any side effect.
    public let consumptionContract: AuthorizationConsumptionContract
    /// Complete logical authorization identity for a future host-owned store.
    public let consumptionBinding: AuthorizationConsumptionBinding

    fileprivate init(authorization: Authorization, validatedAt: EpochSeconds) {
        reference = AuthorizationReference(authorization: authorization)
        self.validatedAt = validatedAt
        consumptionContract = authorization.replay.consumptionContract
        consumptionBinding = authorization.consumptionBinding
    }
}

/// Pure exact validation of one controlled authorization artifact.
public enum AuthorizationValidator: Sendable {
    /// Validates all bindings and explicit lifetime without consuming authority.
    public static func validate(
        _ authorization: Authorization,
        hostCapabilityBoundary: HostCapabilityBoundary,
        context: AuthorizationValidationContext,
        evaluationTime: EpochSeconds
    ) throws -> AuthorizationValidationResult {
        guard
            EvaluationInputValidator.isBound(
                authorization.binding.evaluationInput,
                to: hostCapabilityBoundary
            ), authorization.binding.policySnapshot.isBound(to: hostCapabilityBoundary)
        else {
            throw AuthorizationError.make(.hostAuthorityMismatch, field: .hostAuthority)
        }
        guard authorization.id == context.authorizationID else {
            throw AuthorizationError.make(
                .authorizationIdentityMismatch,
                field: .identifier
            )
        }
        try validateVersionAndGeneration(authorization, context: context)
        try validateBinding(
            authorization,
            hostCapabilityBoundary: hostCapabilityBoundary,
            context: context
        )
        try validateScope(authorization, context: context)
        try validateLifetime(authorization, context: context, at: evaluationTime)
        try validateReplay(authorization, context: context)
        return AuthorizationValidationResult(
            authorization: authorization,
            validatedAt: evaluationTime
        )
    }

    private static func validateVersionAndGeneration(
        _ authorization: Authorization,
        context: AuthorizationValidationContext
    ) throws {
        guard authorization.version == .v1, authorization.version == context.version else {
            throw AuthorizationError.make(.unsupportedVersion, field: .version)
        }
        guard authorization.generation == context.generation,
            authorization.generation.generation
                == authorization.freshness.renewalGeneration.generation
        else { throw AuthorizationError.make(.generationMismatch, field: .generation) }
    }

    private static func validateBinding(
        _ authorization: Authorization,
        hostCapabilityBoundary: HostCapabilityBoundary,
        context: AuthorizationValidationContext
    ) throws {
        let binding = authorization.binding
        guard binding.policyDecision == context.policyDecision else {
            throw AuthorizationError.make(.policyMismatch, field: .policy)
        }
        guard binding.evaluationInput == context.evaluationInput,
            binding.policyDecision.evaluationInput == binding.evaluationInput
        else { throw AuthorizationError.make(.evaluationMismatch, field: .evaluationInput) }
        guard binding.canonicalRequest == context.canonicalRequest,
            binding.canonicalRequest == binding.evaluationInput.canonicalRequest
        else {
            throw AuthorizationError.make(.canonicalRequestMismatch, field: .canonicalRequest)
        }
        guard binding.toolDefinition == context.toolDefinition,
            binding.toolDefinition == binding.evaluationInput.toolReference.definition
        else { throw AuthorizationError.make(.toolMismatch, field: .tool) }
        guard binding.hostAuthority == binding.evaluationInput.hostAuthority else {
            throw AuthorizationError.make(.hostAuthorityMismatch, field: .hostAuthority)
        }
        guard binding.registrySnapshot == context.registrySnapshot else {
            throw AuthorizationError.make(.registryMismatch, field: .registry)
        }
        guard binding.policySnapshot == context.policySnapshot else {
            throw AuthorizationError.make(.policyMismatch, field: .policy)
        }
        try validateSnapshotCoherence(
            binding,
            hostCapabilityBoundary: hostCapabilityBoundary
        )
        guard binding.subjectID == context.subjectID,
            binding.subjectID == binding.evaluationInput.securityContext.subjectID
        else { throw AuthorizationError.make(.subjectMismatch, field: .subject) }
        guard binding.tenantID == context.tenantID,
            binding.tenantID == binding.evaluationInput.securityContext.tenantID
        else { throw AuthorizationError.make(.tenantMismatch, field: .tenant) }
        guard binding.sessionBinding == context.sessionBinding,
            binding.sessionBinding == binding.evaluationInput.securityContext.sessionBinding
        else { throw AuthorizationError.make(.sessionMismatch, field: .session) }
        guard binding.delegationID == context.delegationID,
            binding.delegationID == binding.evaluationInput.securityContext.delegationID
        else { throw AuthorizationError.make(.delegationMismatch, field: .delegation) }
    }

    private static func validateScope(
        _ authorization: Authorization,
        context: AuthorizationValidationContext
    ) throws {
        let recomputed = try AuthorizationIssuer.effectiveScope(
            decision: authorization.binding.policyDecision,
            input: authorization.binding.evaluationInput
        )
        guard authorization.scope.capabilities == recomputed.capabilities,
            authorization.scope.capabilities == context.scope.capabilities
        else {
            throw AuthorizationError.make(.capabilityMismatch, field: .capabilities)
        }
        guard authorization.scope.resources == recomputed.resources,
            authorization.scope.resources == context.scope.resources
        else {
            throw AuthorizationError.make(.resourceMismatch, field: .resources)
        }
    }

    private static func validateLifetime(
        _ authorization: Authorization,
        context: AuthorizationValidationContext,
        at evaluationTime: EpochSeconds
    ) throws {
        let lifetime = authorization.lifetime
        guard lifetime.issuedAt == context.lifetime.issuedAt,
            lifetime.expiresAt == context.lifetime.expiresAt,
            lifetime.maximumLifetimeSeconds == context.lifetime.maximumLifetimeSeconds
        else { throw AuthorizationError.make(.invalidLifetime, field: .lifetime) }
        let input = authorization.binding.evaluationInput
        guard authorization.freshness.evaluationTime == input.evaluationTime else {
            throw AuthorizationError.make(.evaluationMismatch, field: .evaluationInput)
        }
        guard lifetime.issuedAt >= authorization.freshness.evaluationTime else {
            throw AuthorizationError.make(.futureAuthorization, field: .lifetime)
        }
        try validateMaximumEvaluationAge(authorization)
        guard lifetime.expiresAt > lifetime.issuedAt else {
            throw AuthorizationError.make(.invalidLifetime, field: .lifetime)
        }
        let duration = lifetime.expiresAt.value - lifetime.issuedAt.value
        guard duration <= lifetime.maximumLifetimeSeconds,
            duration <= AuthorizationLimits.maximumLifetimeSeconds,
            lifetime.expiresAt <= input.intent.validity.expiresAt,
            lifetime.expiresAt <= input.securityContext.validity.expiresAt,
            input.attestations.allSatisfy({ lifetime.expiresAt <= $0.validity.expiresAt })
        else { throw AuthorizationError.make(.invalidLifetime, field: .lifetime) }
        guard evaluationTime >= lifetime.issuedAt else {
            throw AuthorizationError.make(.futureAuthorization, field: .lifetime)
        }
        guard evaluationTime < lifetime.expiresAt else {
            throw AuthorizationError.make(.expiredAuthorization, field: .lifetime)
        }
    }

    private static func validateMaximumEvaluationAge(
        _ authorization: Authorization
    ) throws {
        let issuedAt = authorization.lifetime.issuedAt
        let evaluationTime = authorization.freshness.evaluationTime
        for obligation in authorization.binding.policyDecision.obligations {
            guard case .maximumEvaluationAgeSeconds(let maximumAge) = obligation else {
                continue
            }
            guard maximumAge > 0,
                maximumAge <= PolicyLimits.maximumEvaluationAgeSeconds,
                issuedAt >= evaluationTime,
                issuedAt.value - evaluationTime.value <= maximumAge
            else {
                throw AuthorizationError.make(.evaluationTooOld, field: .obligation)
            }
        }
    }

    private static func validateReplay(
        _ authorization: Authorization,
        context: AuthorizationValidationContext
    ) throws {
        let replay = authorization.replay
        guard replay.replayID == context.replayID else {
            throw AuthorizationError.make(.invalidReplayIdentity, field: .replay)
        }
        guard replay.consumptionID == context.consumptionID else {
            throw AuthorizationError.make(.consumptionMismatch, field: .consumption)
        }
        guard replay.scope.authorizationID == authorization.id,
            replay.scope.subjectID == authorization.binding.subjectID,
            replay.scope.tenantID == authorization.binding.tenantID,
            replay.scope.sessionBinding == authorization.binding.sessionBinding,
            replay.scope.delegationID == authorization.binding.delegationID,
            replay.scope.canonicalRequest == authorization.binding.canonicalRequest,
            replay.consumptionContract == .atomicSingleUseRequired
        else { throw AuthorizationError.make(.authorizationRejected, field: .replay) }
        let expectedConsumptionBinding = AuthorizationConsumptionBinding(
            authorizationID: authorization.id,
            authorizationGeneration: authorization.generation,
            authorizationBinding: authorization.binding,
            effectiveScope: authorization.scope,
            lifetime: authorization.lifetime,
            freshness: authorization.freshness,
            replayID: replay.replayID,
            consumptionID: replay.consumptionID
        )
        guard authorization.consumptionBinding == expectedConsumptionBinding else {
            throw AuthorizationError.make(.consumptionMismatch, field: .consumption)
        }
    }

    private static func validateSnapshotCoherence(
        _ binding: AuthorizationBinding,
        hostCapabilityBoundary: HostCapabilityBoundary
    ) throws {
        let decisionBinding = binding.policyDecision.binding
        guard decisionBinding.snapshotID == binding.policySnapshot.id,
            decisionBinding.snapshotVersion == binding.policySnapshot.version
        else { throw AuthorizationError.make(.policyMismatch, field: .policy) }
        do {
            let exactPolicy = try binding.policySnapshot.lookup(
                id: decisionBinding.policyID,
                version: decisionBinding.policyVersion
            )
            guard decisionBinding.snapshot == binding.policySnapshot,
                decisionBinding.policyDefinition == exactPolicy
            else { throw AuthorizationError.make(.policyMismatch, field: .policy) }
            let recomputed = try PolicyEvaluator.evaluate(
                decisionID: binding.policyDecision.id,
                input: binding.evaluationInput,
                snapshot: binding.policySnapshot,
                hostCapabilityBoundary: hostCapabilityBoundary,
                policyID: decisionBinding.policyID,
                policyVersion: decisionBinding.policyVersion
            )
            guard recomputed == binding.policyDecision else {
                throw AuthorizationError.make(.policyMismatch, field: .policy)
            }
        } catch {
            throw AuthorizationError.make(.policyMismatch, field: .policy)
        }

        let reference = binding.evaluationInput.toolReference
        guard reference.snapshotID == binding.registrySnapshot.id,
            reference.snapshotVersion == binding.registrySnapshot.version
        else { throw AuthorizationError.make(.registryMismatch, field: .registry) }
        do {
            let lookup = try binding.registrySnapshot.lookup(reference: reference)
            guard lookup.definition == binding.toolDefinition else {
                throw AuthorizationError.make(.toolMismatch, field: .tool)
            }
        } catch let error as AuthorizationError {
            throw error
        } catch {
            throw AuthorizationError.make(.toolMismatch, field: .tool)
        }
    }
}
