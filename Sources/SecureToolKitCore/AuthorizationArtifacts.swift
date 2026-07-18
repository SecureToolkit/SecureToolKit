/// Immutable structurally bound authorization evidence.
///
/// Only `AuthorizationIssuer` constructs this value. It is not execution, does
/// not prove cryptographic authenticity, does not consume replay identity, and
/// contains no callback, endpoint, credential, or secret.
public struct Authorization: Sendable, Hashable {
    /// Exact host-supplied artifact identity.
    public let id: AuthorizationID
    /// Closed understood artifact version.
    public let version: AuthorizationVersion
    /// Exact generation bound to intent renewal.
    public let generation: AuthorizationGeneration
    /// Complete policy, request, tool, registry, and identity binding.
    public let binding: AuthorizationBinding
    /// Effective intersection-only scope.
    public let scope: AuthorizationScope
    /// Explicit bounded lifetime over host-supplied epoch seconds.
    public let lifetime: AuthorizationLifetime
    /// Evaluation time and intent renewal facts.
    public let freshness: AuthorizationFreshness
    /// Replay identity and future atomic-consumption contract.
    public let replay: AuthorizationReplayBinding
    /// Complete non-consuming binding for a future host-owned atomic store.
    public let consumptionBinding: AuthorizationConsumptionBinding

    fileprivate init(
        id: AuthorizationID,
        generation: AuthorizationGeneration,
        binding: AuthorizationBinding,
        scope: AuthorizationScope,
        lifetime: AuthorizationLifetime,
        freshness: AuthorizationFreshness,
        replay: AuthorizationReplayBinding,
        consumptionBinding: AuthorizationConsumptionBinding
    ) {
        self.id = id
        version = .v1
        self.generation = generation
        self.binding = binding
        self.scope = scope
        self.lifetime = lifetime
        self.freshness = freshness
        self.replay = replay
        self.consumptionBinding = consumptionBinding
    }
}

/// Controlled deterministic authorization issuance over exact Phase 4–5 values.
///
/// The host must restrict access to this authority-sensitive API. The issuer
/// authenticates no caller or policy administrator and performs no I/O. It only
/// returns an immutable structural artifact after fail-closed validation.
public enum AuthorizationIssuer: Sendable {
    /// Issues one exact authorization or rejects without partial output.
    public static func issue(
        hostCapabilityBoundary: HostCapabilityBoundary,
        id: AuthorizationID,
        replayID: AuthorizationReplayID,
        consumptionID: AuthorizationConsumptionID,
        generation: AuthorizationGeneration,
        decision: PolicyDecision,
        evaluationInput: EvaluationInput,
        registrySnapshot: ToolRegistrySnapshot,
        policySnapshot: PolicySnapshot,
        issuedAt: EpochSeconds,
        lifetimeRequest: AuthorizationLifetimeRequest
    ) throws -> Authorization {
        try AuthorizationChecks.validateIssuanceHostBoundary(
            evaluationInput: evaluationInput,
            policySnapshot: policySnapshot,
            hostCapabilityBoundary: hostCapabilityBoundary
        )
        try AuthorizationChecks.validateAllowedDecision(decision)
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
        try AuthorizationChecks.validateGeneration(generation, input: evaluationInput)

        let scope = try AuthorizationChecks.effectiveScope(
            decision: decision,
            input: evaluationInput
        )
        let lifetime = try AuthorizationChecks.authorizationLifetime(
            request: lifetimeRequest,
            input: evaluationInput,
            issuedAt: issuedAt
        )
        try AuthorizationChecks.validateObligations(
            decision.obligations,
            input: evaluationInput,
            issuedAt: issuedAt
        )
        let binding = AuthorizationBinding(
            policyDecision: decision,
            evaluationInput: evaluationInput,
            registrySnapshot: registrySnapshot,
            policySnapshot: policySnapshot
        )
        let replayScope = AuthorizationReplayScope(
            authorizationID: id,
            subjectID: binding.subjectID,
            tenantID: binding.tenantID,
            sessionBinding: binding.sessionBinding,
            delegationID: binding.delegationID,
            canonicalRequest: binding.canonicalRequest
        )
        let freshness = AuthorizationFreshness(
            evaluationTime: evaluationInput.evaluationTime,
            renewalGeneration: evaluationInput.renewalGeneration
        )
        let replay = AuthorizationReplayBinding(
            replayID: replayID,
            consumptionID: consumptionID,
            scope: replayScope
        )
        let consumptionBinding = AuthorizationConsumptionBinding(
            authorizationID: id,
            authorizationGeneration: generation,
            authorizationBinding: binding,
            effectiveScope: scope,
            lifetime: lifetime,
            freshness: freshness,
            replayID: replayID,
            consumptionID: consumptionID
        )
        return Authorization(
            id: id,
            generation: generation,
            binding: binding,
            scope: scope,
            lifetime: lifetime,
            freshness: freshness,
            replay: replay,
            consumptionBinding: consumptionBinding
        )
    }

}
