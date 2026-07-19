/// Complete immutable selection of the Authorization values to which a future
/// human-confirmation flow may be bound.
///
/// This value is prospective evidence only. It is neither a Phase 6 nor a
/// Phase 7 Authorization, grants no authority, performs no Consumption, and
/// cannot authorize Execution. Construction is restricted to ``construct``.
public struct ProspectiveAuthorizationBinding: Sendable, Hashable {
    /// Closed prospective-binding representation version.
    public let representationVersion: ProspectiveAuthorizationBindingVersion
    /// Closed Phase 7 semantic version.
    public let semanticVersion: Phase7SemanticVersion
    /// Exact Host-selected future Phase 7 Authorization identity.
    public let authorizationID: Phase7AuthorizationID
    /// Closed future Phase 7 Authorization representation version.
    public let authorizationVersion: Phase7AuthorizationVersion
    /// Exact positive Intent-renewal-bound generation.
    public let authorizationGeneration: AuthorizationGeneration
    /// Complete unchanged Phase 1–6 Authorization binding fields.
    public let frozenAuthorizationBinding: AuthorizationBinding
    /// Exact intersection-only effective scope recomputed by the core.
    public let effectiveScope: AuthorizationScope
    /// Exact inclusive issue and exclusive expiry interval.
    public let lifetime: AuthorizationLifetime
    /// Exact evaluation time and Intent renewal generation.
    public let freshness: AuthorizationFreshness
    /// Exact Host-selected replay correlation identity.
    public let replayID: Phase7ReplayID
    /// Exact Host-selected future Consumption correlation identity.
    public let consumptionID: Phase7ConsumptionID
    /// Mandatory declarative Host-side atomic single-use contract.
    public let consumptionContract: Phase7ConsumptionContract

    private init(
        authorizationID: Phase7AuthorizationID,
        authorizationGeneration: AuthorizationGeneration,
        frozenAuthorizationBinding: AuthorizationBinding,
        effectiveScope: AuthorizationScope,
        lifetime: AuthorizationLifetime,
        freshness: AuthorizationFreshness,
        replayID: Phase7ReplayID,
        consumptionID: Phase7ConsumptionID
    ) {
        representationVersion = .v1
        semanticVersion = .v1
        self.authorizationID = authorizationID
        authorizationVersion = .v1
        self.authorizationGeneration = authorizationGeneration
        self.frozenAuthorizationBinding = frozenAuthorizationBinding
        self.effectiveScope = effectiveScope
        self.lifetime = lifetime
        self.freshness = freshness
        self.replayID = replayID
        self.consumptionID = consumptionID
        consumptionContract = .atomicSingleUseRequired
    }

    /// Constructs the exact prospective values for a later confirmation flow.
    ///
    /// All authority, policy, Registry, identity, time, obligation, and scope
    /// checks are repeated from explicit retained inputs. The operation is pure,
    /// reads no ambient clock, and returns no partial value on failure. It makes
    /// no trusted-time, authenticity, replay-prevention, or atomicity claim.
    /// Validation remains non-consuming; the Host must later provide genuine
    /// Confirmation Authority, atomically Consume the final exact binding, and
    /// keep Execution outside this library. The lifecycle is:
    ///
    /// ```text
    /// 1. freeze Evaluation Input; 2. evaluate Policy; 3. derive Requirement;
    /// 4. construct prospective binding; 5. construct Challenge binding;
    /// 6. construct Challenge; 7. present and collect an explicit response;
    /// 8. construct an affirmative Artifact; 9. validate to Eligibility;
    /// 10. repeat frozen issuance checks; 11. construct Phase 7 Authorization;
    /// 12. construct final Consumption binding; 13. validate Authorization;
    /// 14. Host atomically consumes exactly once; 15. Host may then execute.
    /// ```
    public static func construct(
        requirement: ConfirmationRequirement,
        hostCapabilityBoundary: HostCapabilityBoundary,
        authorizationID: Phase7AuthorizationID,
        authorizationGeneration: UInt64,
        registrySnapshot: ToolRegistrySnapshot,
        policySnapshot: PolicySnapshot,
        issuedAt: EpochSeconds,
        lifetimeRequest: AuthorizationLifetimeRequest,
        replayID: Phase7ReplayID,
        consumptionID: Phase7ConsumptionID
    ) throws -> Self {
        let decision = requirement.policyDecision
        let input = decision.evaluationInput

        do {
            try AuthorizationChecks.validateIssuanceHostBoundary(
                evaluationInput: input,
                policySnapshot: policySnapshot,
                hostCapabilityBoundary: hostCapabilityBoundary
            )
            let rederived = try ConfirmationRequirement.derive(from: decision)
            guard rederived == requirement else {
                throw Phase7Failure.make(.invalidRequirement, field: .requirement)
            }
            try AuthorizationChecks.validateDecisionEvaluationInput(
                decision: decision,
                evaluationInput: input
            )
            try AuthorizationChecks.validateRegistryBinding(
                input: input,
                snapshot: registrySnapshot
            )
            try AuthorizationChecks.validateIdentityBinding(input)

            let generation = try AuthorizationGeneration(authorizationGeneration)
            try AuthorizationChecks.validateGeneration(generation, input: input)
            let lifetime = try AuthorizationChecks.authorizationLifetime(
                request: lifetimeRequest,
                input: input,
                issuedAt: issuedAt
            )

            try AuthorizationChecks.validatePolicyBinding(
                decision: decision,
                snapshot: policySnapshot,
                hostCapabilityBoundary: hostCapabilityBoundary
            )
            try validateProspectiveObligations(
                decision.obligations,
                input: input,
                issuedAt: issuedAt
            )
            let scope = try AuthorizationChecks.effectiveScope(
                decision: decision,
                input: input
            )
            let binding = AuthorizationBinding(
                policyDecision: decision,
                evaluationInput: input,
                registrySnapshot: registrySnapshot,
                policySnapshot: policySnapshot
            )
            let freshness = AuthorizationFreshness(
                evaluationTime: input.evaluationTime,
                renewalGeneration: input.renewalGeneration
            )
            return Self(
                authorizationID: authorizationID,
                authorizationGeneration: generation,
                frozenAuthorizationBinding: binding,
                effectiveScope: scope,
                lifetime: lifetime,
                freshness: freshness,
                replayID: replayID,
                consumptionID: consumptionID
            )
        } catch let failure as Phase7Failure {
            throw failure
        } catch let error as AuthorizationError {
            throw map(error)
        } catch {
            throw Phase7Failure.make(
                .prospectiveAuthorizationMismatch, field: .prospectiveAuthorization)
        }
    }

    private static func validateProspectiveObligations(
        _ obligations: [PolicyObligation],
        input: EvaluationInput,
        issuedAt: EpochSeconds
    ) throws {
        for obligation in obligations {
            switch obligation {
            case .requireConfirmation, .requireSingleUseAuthorization:
                continue
            case .requireAuditEvent:
                throw Phase7Failure.make(.obligationUnsatisfied, field: .policy)
            case .maximumEvaluationAgeSeconds(let maximumAge):
                guard maximumAge > 0,
                    maximumAge <= PolicyLimits.maximumEvaluationAgeSeconds,
                    issuedAt >= input.evaluationTime,
                    issuedAt.value - input.evaluationTime.value <= maximumAge
                else {
                    throw Phase7Failure.make(.freshnessInvalid, field: .freshness)
                }
            case .requireCompleteInfluenceBoundary(let boundaryID):
                guard
                    input.influences.collections.contains(where: {
                        $0.boundaryID == boundaryID && $0.completeness == .complete
                    })
                else {
                    throw Phase7Failure.make(.obligationUnsatisfied, field: .policy)
                }
            }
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
            return .make(.prospectiveAuthorizationMismatch, field: .prospectiveAuthorization)
        }
    }
}
