/// Non-authoritative expected capability/resource scope supplied for validation.
public struct AuthorizationScopeClaim: Sendable, Hashable {
    /// Unique capabilities in deterministic exact order.
    public let capabilities: [CapabilityID]
    /// Unique exact resources in deterministic identifier order.
    public let resources: [ResourceID]

    /// Validates a bounded scope claim without granting it.
    public init(capabilities: [CapabilityID], resources: [ResourceID]) throws {
        guard capabilities.count <= AuthorizationLimits.maximumCapabilities else {
            throw AuthorizationError.make(
                .capabilityMismatch,
                field: .capabilities,
                limit: UInt64(AuthorizationLimits.maximumCapabilities)
            )
        }
        guard resources.count <= AuthorizationLimits.maximumResources else {
            throw AuthorizationError.make(
                .resourceMismatch,
                field: .resources,
                limit: UInt64(AuthorizationLimits.maximumResources)
            )
        }
        guard Set(capabilities).count == capabilities.count else {
            throw AuthorizationError.make(.capabilityMismatch, field: .capabilities)
        }
        guard Set(resources).count == resources.count else {
            throw AuthorizationError.make(.resourceMismatch, field: .resources)
        }
        for resource in resources {
            do {
                try Phase4Validation.validateLegacyIdentifier(resource.rawValue, field: .resources)
            } catch {
                throw AuthorizationError.make(.resourceMismatch, field: .resources)
            }
        }
        self.capabilities = capabilities.sorted { $0.rawValue < $1.rawValue }
        self.resources = resources.sorted { $0.rawValue < $1.rawValue }
    }
}

/// Effective scope computed by `AuthorizationIssuer` through intersection only.
///
/// There is no public initializer. This value is not execution and cannot be
/// broadened after issuance.
public struct AuthorizationScope: Sendable, Hashable {
    /// Effective capabilities, each present in definition, intent, request, and policy.
    public let capabilities: [CapabilityID]
    /// Effective resources, each present in intent, request, and policy.
    public let resources: [ResourceID]

}

/// Explicit untrusted lifetime request for controlled issuance.
public struct AuthorizationLifetimeRequest: Sendable, Hashable {
    /// Requested exclusive expiry.
    public let expiresAt: EpochSeconds
    /// Host-selected maximum duration for this request.
    public let maximumLifetimeSeconds: UInt64

    /// Validates only the public maximum; issuance binds explicit evaluation time.
    public init(expiresAt: EpochSeconds, maximumLifetimeSeconds: UInt64) throws {
        guard maximumLifetimeSeconds > 0,
            maximumLifetimeSeconds <= AuthorizationLimits.maximumLifetimeSeconds
        else {
            throw AuthorizationError.make(
                .lifetimeLimitExceeded,
                field: .lifetime,
                limit: AuthorizationLimits.maximumLifetimeSeconds
            )
        }
        self.expiresAt = expiresAt
        self.maximumLifetimeSeconds = maximumLifetimeSeconds
    }
}

/// Exact lifetime expectation supplied to authorization validation.
public struct AuthorizationLifetimeExpectation: Sendable, Hashable {
    /// Expected inclusive issue time.
    public let issuedAt: EpochSeconds
    /// Expected exclusive expiry.
    public let expiresAt: EpochSeconds
    /// Expected host-selected maximum duration.
    public let maximumLifetimeSeconds: UInt64

    /// Creates an expectation; it grants no authority and reads no clock.
    public init(
        issuedAt: EpochSeconds,
        expiresAt: EpochSeconds,
        maximumLifetimeSeconds: UInt64
    ) {
        self.issuedAt = issuedAt
        self.expiresAt = expiresAt
        self.maximumLifetimeSeconds = maximumLifetimeSeconds
    }
}

/// Controlled explicit authorization lifetime with no trusted-time claim.
public struct AuthorizationLifetime: Sendable, Hashable {
    /// Explicit inclusive host-supplied issue time. It is no earlier than the
    /// bound evaluation time and may follow it only within bound freshness obligations.
    public let issuedAt: EpochSeconds
    /// Exclusive expiry bounded by every applicable input expiry.
    public let expiresAt: EpochSeconds
    /// Explicit maximum duration applied during issuance.
    public let maximumLifetimeSeconds: UInt64

}

/// Exact freshness and renewal facts retained by authorization.
public struct AuthorizationFreshness: Sendable, Hashable {
    /// Explicit Phase 4 evaluation time; no ambient clock is read.
    public let evaluationTime: EpochSeconds
    /// Exact intent renewal generation.
    public let renewalGeneration: IntentRenewalGeneration

}

/// Declarative requirement for future host-side consumption.
///
/// Phase 6 implements no storage or consumption behavior. The case means a host
/// must atomically record one consumption before execution in a later integration.
public enum AuthorizationConsumptionContract: Sendable, Hashable {
    /// Host consumption must be atomic and succeed at most once.
    case atomicSingleUseRequired
}

/// Exact replay scope; identity alone does not enforce single use.
public struct AuthorizationReplayScope: Sendable, Hashable {
    /// Authorization artifact identity.
    public let authorizationID: AuthorizationID
    /// Exact authenticated subject.
    public let subjectID: SubjectID
    /// Exact tenant boundary.
    public let tenantID: TenantID
    /// Exact session or session-independent state.
    public let sessionBinding: SecuritySessionBinding
    /// Optional exact delegation identity.
    public let delegationID: DelegationID?
    /// Exact canonical request associated with future consumption.
    public let canonicalRequest: CanonicalRequest

}

/// Controlled replay and future consumption binding.
public struct AuthorizationReplayBinding: Sendable, Hashable {
    /// Host-supplied replay identity.
    public let replayID: AuthorizationReplayID
    /// Identity for one future consumption record.
    public let consumptionID: AuthorizationConsumptionID
    /// Exact replay scope.
    public let scope: AuthorizationReplayScope
    /// Explicit single-use host contract; not storage enforcement.
    public let consumptionContract: AuthorizationConsumptionContract

    init(
        replayID: AuthorizationReplayID,
        consumptionID: AuthorizationConsumptionID,
        scope: AuthorizationReplayScope
    ) {
        self.replayID = replayID
        self.consumptionID = consumptionID
        self.scope = scope
        consumptionContract = .atomicSingleUseRequired
    }
}

/// Complete structural identity for a future host-owned atomic consumption.
///
/// This immutable value is not a receipt, reservation, uniqueness proof, store,
/// or consumption result. Reused descriptive IDs remain distinguishable because
/// the complete authorization state participates in structural equality.
public struct AuthorizationConsumptionBinding: Sendable, Hashable {
    /// Exact authorization artifact identity.
    public let authorizationID: AuthorizationID
    /// Exact authorization representation version.
    public let authorizationVersion: AuthorizationVersion
    /// Exact renewal-bound authorization generation.
    public let authorizationGeneration: AuthorizationGeneration
    /// Complete policy, input, request, tool, registry, host, and identity state.
    public let authorizationBinding: AuthorizationBinding
    /// Exact effective capability and resource scope.
    public let effectiveScope: AuthorizationScope
    /// Exact issue and expiry interval.
    public let lifetime: AuthorizationLifetime
    /// Exact evaluation and renewal facts.
    public let freshness: AuthorizationFreshness
    /// Caller-supplied replay correlation identity.
    public let replayID: AuthorizationReplayID
    /// Caller-supplied future consumption correlation identity.
    public let consumptionID: AuthorizationConsumptionID
    /// Declarative atomic single-use host requirement.
    public let consumptionContract: AuthorizationConsumptionContract

    init(
        authorizationID: AuthorizationID,
        authorizationGeneration: AuthorizationGeneration,
        authorizationBinding: AuthorizationBinding,
        effectiveScope: AuthorizationScope,
        lifetime: AuthorizationLifetime,
        freshness: AuthorizationFreshness,
        replayID: AuthorizationReplayID,
        consumptionID: AuthorizationConsumptionID
    ) {
        self.authorizationID = authorizationID
        authorizationVersion = .v1
        self.authorizationGeneration = authorizationGeneration
        self.authorizationBinding = authorizationBinding
        self.effectiveScope = effectiveScope
        self.lifetime = lifetime
        self.freshness = freshness
        self.replayID = replayID
        self.consumptionID = consumptionID
        consumptionContract = .atomicSingleUseRequired
    }
}

/// Complete exact structural binding for one authorization artifact.
public struct AuthorizationBinding: Sendable, Hashable {
    /// Exact controlled policy decision.
    public let policyDecision: PolicyDecision
    /// Exact validated Phase 4 evaluation input.
    public let evaluationInput: EvaluationInput
    /// Exact canonical request.
    public let canonicalRequest: CanonicalRequest
    /// Exact immutable tool definition.
    public let toolDefinition: ToolDefinition
    /// Exact authenticated host authority and its immutable ceilings.
    public let hostAuthority: HostAuthority
    /// Complete immutable registry snapshot.
    public let registrySnapshot: ToolRegistrySnapshot
    /// Complete immutable policy snapshot.
    public let policySnapshot: PolicySnapshot
    /// Exact authenticated subject.
    public let subjectID: SubjectID
    /// Exact tenant boundary.
    public let tenantID: TenantID
    /// Exact session state.
    public let sessionBinding: SecuritySessionBinding
    /// Optional exact delegation identity.
    public let delegationID: DelegationID?

    init(
        policyDecision: PolicyDecision,
        evaluationInput: EvaluationInput,
        registrySnapshot: ToolRegistrySnapshot,
        policySnapshot: PolicySnapshot
    ) {
        self.policyDecision = policyDecision
        self.evaluationInput = evaluationInput
        canonicalRequest = evaluationInput.canonicalRequest
        toolDefinition = evaluationInput.toolReference.definition
        hostAuthority = evaluationInput.hostAuthority
        self.registrySnapshot = registrySnapshot
        self.policySnapshot = policySnapshot
        subjectID = evaluationInput.securityContext.subjectID
        tenantID = evaluationInput.securityContext.tenantID
        sessionBinding = evaluationInput.securityContext.sessionBinding
        delegationID = evaluationInput.securityContext.delegationID
    }
}
