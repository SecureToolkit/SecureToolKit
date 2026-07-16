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
        guard
            EvaluationInputValidator.isBound(
                evaluationInput,
                to: hostCapabilityBoundary
            )
        else {
            throw AuthorizationError.make(.hostAuthorityMismatch, field: .hostAuthority)
        }
        guard policySnapshot.isBound(to: hostCapabilityBoundary) else {
            throw AuthorizationError.make(.hostAuthorityMismatch, field: .policy)
        }
        guard decision.outcome == .allow else {
            let reason: AuthorizationFailureReason =
                decision.outcome == .requireConfirmation
                ? .confirmationRequired : .decisionNotAllowed
            throw AuthorizationError.make(reason, field: .policy)
        }
        guard decision.evaluationInput == evaluationInput else {
            throw AuthorizationError.make(.evaluationMismatch, field: .evaluationInput)
        }
        try validatePolicyBinding(
            decision: decision,
            snapshot: policySnapshot,
            hostCapabilityBoundary: hostCapabilityBoundary
        )
        try validateRegistryBinding(input: evaluationInput, snapshot: registrySnapshot)
        try validateIdentityBinding(evaluationInput)
        guard generation.generation == evaluationInput.renewalGeneration.generation else {
            throw AuthorizationError.make(.generationMismatch, field: .generation)
        }

        let scope = try effectiveScope(decision: decision, input: evaluationInput)
        let lifetime = try authorizationLifetime(
            request: lifetimeRequest,
            input: evaluationInput,
            issuedAt: issuedAt
        )
        try validateObligations(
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

    private static func validatePolicyBinding(
        decision: PolicyDecision,
        snapshot: PolicySnapshot,
        hostCapabilityBoundary: HostCapabilityBoundary
    ) throws {
        guard decision.binding.snapshot == snapshot,
            decision.binding.snapshotID == snapshot.id,
            decision.binding.snapshotVersion == snapshot.version
        else { throw AuthorizationError.make(.policyMismatch, field: .policy) }
        do {
            let exactPolicy = try snapshot.lookup(
                id: decision.binding.policyID,
                version: decision.binding.policyVersion
            )
            guard decision.binding.policyDefinition == exactPolicy else {
                throw AuthorizationError.make(.policyMismatch, field: .policy)
            }
            let recomputed = try PolicyEvaluator.evaluate(
                decisionID: decision.id,
                input: decision.evaluationInput,
                snapshot: snapshot,
                hostCapabilityBoundary: hostCapabilityBoundary,
                policyID: decision.binding.policyID,
                policyVersion: decision.binding.policyVersion
            )
            guard recomputed == decision else {
                throw AuthorizationError.make(.policyMismatch, field: .policy)
            }
        } catch {
            throw AuthorizationError.make(.policyMismatch, field: .policy)
        }
    }

    private static func validateRegistryBinding(
        input: EvaluationInput,
        snapshot: ToolRegistrySnapshot
    ) throws {
        guard input.toolReference.snapshotID == snapshot.id,
            input.toolReference.snapshotVersion == snapshot.version
        else { throw AuthorizationError.make(.registryMismatch, field: .registry) }
        do {
            _ = try snapshot.lookup(reference: input.toolReference)
        } catch {
            throw AuthorizationError.make(.toolMismatch, field: .tool)
        }
    }

    private static func validateIdentityBinding(_ input: EvaluationInput) throws {
        guard input.intent.subjectID == input.securityContext.subjectID else {
            throw AuthorizationError.make(.subjectMismatch, field: .subject)
        }
        guard input.intent.tenantID == input.securityContext.tenantID else {
            throw AuthorizationError.make(.tenantMismatch, field: .tenant)
        }
        guard input.intent.sessionBinding == input.securityContext.sessionBinding else {
            throw AuthorizationError.make(.sessionMismatch, field: .session)
        }
        let request = input.canonicalRequest
        let definition = input.toolReference.definition
        guard request.toolID == definition.toolID,
            request.toolVersion == definition.version,
            request.definitionID == definition.id,
            request.toolReference.definition == definition,
            request.schemaDefinition == definition.schemaDefinition,
            request.schemaID == definition.schemaDefinition.id,
            request.schemaVersion == definition.schemaDefinition.version,
            request.boundResources == input.requestedScope.resourceScope.resources
        else {
            throw AuthorizationError.make(.canonicalRequestMismatch, field: .canonicalRequest)
        }
    }

    private static func validateObligations(
        _ obligations: [PolicyObligation],
        input: EvaluationInput,
        issuedAt: EpochSeconds
    ) throws {
        for obligation in obligations {
            switch obligation {
            case .requireConfirmation:
                throw AuthorizationError.make(.confirmationRequired, field: .obligation)
            case .requireAuditEvent:
                throw AuthorizationError.make(.obligationUnsatisfied, field: .obligation)
            case .maximumEvaluationAgeSeconds(let maximumAge):
                guard issuedAt >= input.evaluationTime,
                    issuedAt.value - input.evaluationTime.value <= maximumAge
                else {
                    throw AuthorizationError.make(.evaluationTooOld, field: .obligation)
                }
            case .requireSingleUseAuthorization:
                continue
            case .requireCompleteInfluenceBoundary(let boundaryID):
                guard
                    input.influences.collections.contains(where: {
                        $0.boundaryID == boundaryID && $0.completeness == .complete
                    })
                else {
                    throw AuthorizationError.make(.obligationUnsatisfied, field: .obligation)
                }
            }
        }
    }

    static func effectiveScope(
        decision: PolicyDecision,
        input: EvaluationInput
    ) throws -> AuthorizationScope {
        let definition = input.toolReference.definition.maximumCapabilities.map(\.id)
        let intendedCapabilities = input.intent.scope.capabilityScope.capabilities
        let requestedCapabilities = input.requestedScope.capabilityScope.capabilities
        let policyCapabilities = decision.constrainedCapabilities
        let hostCapabilities = input.hostAuthority.scope.capabilities
        let capabilities = requestedCapabilities.filter {
            definition.contains($0)
                && hostCapabilities.contains($0)
                && intendedCapabilities.contains($0)
                && policyCapabilities.contains($0)
        }
        guard capabilities == policyCapabilities else {
            throw AuthorizationError.make(.capabilityMismatch, field: .capabilities)
        }

        let intendedResources = input.intent.scope.resourceScope.resources
        let requestedResources = input.requestedScope.resourceScope.resources
        let policyResources = decision.constrainedResources
        let hostResources = input.hostAuthority.scope.resources
        let resources = requestedResources.filter {
            hostResources.contains($0)
                && intendedResources.contains($0)
                && policyResources.contains($0)
                && input.canonicalRequest.boundResources.contains($0)
        }
        guard resources == policyResources else {
            throw AuthorizationError.make(.resourceMismatch, field: .resources)
        }
        return AuthorizationScope(capabilities: capabilities, resources: resources)
    }

    private static func authorizationLifetime(
        request: AuthorizationLifetimeRequest,
        input: EvaluationInput,
        issuedAt: EpochSeconds
    ) throws -> AuthorizationLifetime {
        guard issuedAt >= input.evaluationTime else {
            throw AuthorizationError.make(.futureAuthorization, field: .lifetime)
        }
        guard request.expiresAt > issuedAt else {
            throw AuthorizationError.make(.invalidLifetime, field: .lifetime)
        }
        let duration = request.expiresAt.value - issuedAt.value
        guard duration <= request.maximumLifetimeSeconds,
            duration <= AuthorizationLimits.maximumLifetimeSeconds
        else {
            throw AuthorizationError.make(
                .lifetimeLimitExceeded,
                field: .lifetime,
                limit: AuthorizationLimits.maximumLifetimeSeconds
            )
        }
        guard request.expiresAt <= input.intent.validity.expiresAt,
            request.expiresAt <= input.securityContext.validity.expiresAt,
            input.attestations.allSatisfy({ request.expiresAt <= $0.validity.expiresAt })
        else { throw AuthorizationError.make(.invalidLifetime, field: .lifetime) }
        return AuthorizationLifetime(
            issuedAt: issuedAt,
            expiresAt: request.expiresAt,
            maximumLifetimeSeconds: request.maximumLifetimeSeconds
        )
    }
}
