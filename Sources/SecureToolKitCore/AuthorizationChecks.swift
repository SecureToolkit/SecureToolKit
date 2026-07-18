enum AuthorizationChecks: Sendable {
    static func validateIssuanceHostBoundary(
        evaluationInput: EvaluationInput,
        policySnapshot: PolicySnapshot,
        hostCapabilityBoundary: HostCapabilityBoundary
    ) throws {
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
    }

    static func validateAllowedDecision(_ decision: PolicyDecision) throws {
        guard decision.outcome == .allow else {
            let reason: AuthorizationFailureReason =
                decision.outcome == .requireConfirmation
                ? .confirmationRequired : .decisionNotAllowed
            throw AuthorizationError.make(reason, field: .policy)
        }
    }

    static func validateDecisionEvaluationInput(
        decision: PolicyDecision,
        evaluationInput: EvaluationInput
    ) throws {
        guard decision.evaluationInput == evaluationInput else {
            throw AuthorizationError.make(.evaluationMismatch, field: .evaluationInput)
        }
    }

    static func validatePolicyBinding(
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

    static func validateRegistryBinding(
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

    static func validateIdentityBinding(_ input: EvaluationInput) throws {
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

    static func validateGeneration(
        _ generation: AuthorizationGeneration,
        input: EvaluationInput
    ) throws {
        guard generation.generation == input.renewalGeneration.generation else {
            throw AuthorizationError.make(.generationMismatch, field: .generation)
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

    static func authorizationLifetime(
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

    static func validateObligations(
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

    static func validateAuthorizationHostBoundary(
        _ authorization: Authorization,
        hostCapabilityBoundary: HostCapabilityBoundary
    ) throws {
        guard
            EvaluationInputValidator.isBound(
                authorization.binding.evaluationInput,
                to: hostCapabilityBoundary
            ), authorization.binding.policySnapshot.isBound(to: hostCapabilityBoundary)
        else {
            throw AuthorizationError.make(.hostAuthorityMismatch, field: .hostAuthority)
        }
    }

    static func validateAuthorizationIdentity(
        _ authorization: Authorization,
        context: AuthorizationValidationContext
    ) throws {
        guard authorization.id == context.authorizationID else {
            throw AuthorizationError.make(
                .authorizationIdentityMismatch,
                field: .identifier
            )
        }
    }

    static func validateVersionAndGeneration(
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

    static func validateBinding(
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

    static func validateScope(
        _ authorization: Authorization,
        context: AuthorizationValidationContext
    ) throws {
        let recomputed = try effectiveScope(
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

    static func validateLifetime(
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

    static func validateReplay(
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

    private static func validateSnapshotCoherence(
        _ binding: AuthorizationBinding,
        hostCapabilityBoundary: HostCapabilityBoundary
    ) throws {
        try validatePolicyBinding(
            decision: binding.policyDecision,
            snapshot: binding.policySnapshot,
            hostCapabilityBoundary: hostCapabilityBoundary
        )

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
