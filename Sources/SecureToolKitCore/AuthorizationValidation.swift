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
        try AuthorizationChecks.validateAuthorizationHostBoundary(
            authorization,
            hostCapabilityBoundary: hostCapabilityBoundary
        )
        try AuthorizationChecks.validateAuthorizationIdentity(authorization, context: context)
        try AuthorizationChecks.validateVersionAndGeneration(authorization, context: context)
        try AuthorizationChecks.validateBinding(
            authorization,
            hostCapabilityBoundary: hostCapabilityBoundary,
            context: context
        )
        try AuthorizationChecks.validateScope(authorization, context: context)
        try AuthorizationChecks.validateLifetime(
            authorization,
            context: context,
            at: evaluationTime
        )
        try AuthorizationChecks.validateReplay(authorization, context: context)
        return AuthorizationValidationResult(
            authorization: authorization,
            validatedAt: evaluationTime
        )
    }
}
