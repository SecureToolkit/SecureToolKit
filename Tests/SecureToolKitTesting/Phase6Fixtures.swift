import SecureToolKitCore
import XCTest

struct Phase6Fixture {
    let phase4: Phase4Fixture
    let evaluationInput: EvaluationInput
    let registrySnapshot: ToolRegistrySnapshot
    let policySnapshot: PolicySnapshot
    let decision: PolicyDecision

    init(
        session: SecuritySessionBinding = .session(phase4Session),
        rules: [PolicyRule]? = nil
    ) throws {
        phase4 = try Phase4Fixture(session: session)
        evaluationInput = try phase4.evaluationInput()
        registrySnapshot = try makeInitialSnapshot(definitions: [phase4.lookup.definition])
        policySnapshot = try phase5Snapshot(policies: [phase5Policy(rules: rules)])
        decision = try PolicyEvaluator.evaluate(
            decisionID: DecisionID(validating: "authorization-decision"),
            input: evaluationInput,
            snapshot: policySnapshot,
            hostCapabilityBoundary: phase4HostCapabilityBoundary,
            policyID: phase5PolicyID,
            policyVersion: phase5PolicyVersion
        )
    }

    func authorization(
        id: String = "authorization-1",
        replayID: String = "replay-1",
        consumptionID: String = "consumption-1",
        generation: UInt64 = 1,
        decision: PolicyDecision? = nil,
        evaluationInput: EvaluationInput? = nil,
        registrySnapshot: ToolRegistrySnapshot? = nil,
        policySnapshot: PolicySnapshot? = nil,
        expiresAt: UInt64 = 105,
        issuedAt: UInt64 = 100,
        maximumLifetime: UInt64 = 10,
        hostCapabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary
    ) throws -> Authorization {
        try AuthorizationIssuer.issue(
            hostCapabilityBoundary: hostCapabilityBoundary,
            id: AuthorizationID(validating: id),
            replayID: AuthorizationReplayID(validating: replayID),
            consumptionID: AuthorizationConsumptionID(validating: consumptionID),
            generation: AuthorizationGeneration(generation),
            decision: decision ?? self.decision,
            evaluationInput: evaluationInput ?? self.evaluationInput,
            registrySnapshot: registrySnapshot ?? self.registrySnapshot,
            policySnapshot: policySnapshot ?? self.policySnapshot,
            issuedAt: phase4Time(issuedAt),
            lifetimeRequest: AuthorizationLifetimeRequest(
                expiresAt: phase4Time(expiresAt),
                maximumLifetimeSeconds: maximumLifetime
            )
        )
    }

    func context(
        for authorization: Authorization,
        authorizationID: AuthorizationID? = nil,
        version: AuthorizationVersion = .v1,
        generation: AuthorizationGeneration? = nil,
        policyDecision: PolicyDecision? = nil,
        evaluationInput: EvaluationInput? = nil,
        canonicalRequest: CanonicalRequest? = nil,
        toolDefinition: ToolDefinition? = nil,
        registrySnapshot: ToolRegistrySnapshot? = nil,
        policySnapshot: PolicySnapshot? = nil,
        subjectID: SubjectID? = nil,
        tenantID: TenantID? = nil,
        sessionBinding: SecuritySessionBinding? = nil,
        delegationID: DelegationID? = nil,
        scope: AuthorizationScopeClaim? = nil,
        lifetime: AuthorizationLifetimeExpectation? = nil,
        replayID: AuthorizationReplayID? = nil,
        consumptionID: AuthorizationConsumptionID? = nil
    ) throws -> AuthorizationValidationContext {
        let binding = authorization.binding
        let resolvedScope: AuthorizationScopeClaim
        if let scope {
            resolvedScope = scope
        } else {
            resolvedScope = try AuthorizationScopeClaim(
                capabilities: authorization.scope.capabilities,
                resources: authorization.scope.resources
            )
        }
        return AuthorizationValidationContext(
            authorizationID: authorizationID ?? authorization.id,
            version: version,
            generation: generation ?? authorization.generation,
            policyDecision: policyDecision ?? binding.policyDecision,
            evaluationInput: evaluationInput ?? binding.evaluationInput,
            canonicalRequest: canonicalRequest ?? binding.canonicalRequest,
            toolDefinition: toolDefinition ?? binding.toolDefinition,
            registrySnapshot: registrySnapshot ?? binding.registrySnapshot,
            policySnapshot: policySnapshot ?? binding.policySnapshot,
            subjectID: subjectID ?? binding.subjectID,
            tenantID: tenantID ?? binding.tenantID,
            sessionBinding: sessionBinding ?? binding.sessionBinding,
            delegationID: delegationID ?? binding.delegationID,
            scope: resolvedScope,
            lifetime: lifetime
                ?? AuthorizationLifetimeExpectation(
                    issuedAt: authorization.lifetime.issuedAt,
                    expiresAt: authorization.lifetime.expiresAt,
                    maximumLifetimeSeconds: authorization.lifetime.maximumLifetimeSeconds
                ),
            replayID: replayID ?? authorization.replay.replayID,
            consumptionID: consumptionID ?? authorization.replay.consumptionID
        )
    }
}

func assertAuthorizationError(
    _ reason: AuthorizationFailureReason,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ operation: () throws -> Void
) {
    XCTAssertThrowsError(try operation(), file: file, line: line) { error in
        guard let authorizationError = error as? AuthorizationError else {
            return XCTFail("Expected AuthorizationError", file: file, line: line)
        }
        XCTAssertEqual(authorizationError.reason, reason, file: file, line: line)
    }
}

func phase6Validate(
    _ authorization: Authorization,
    hostCapabilityBoundary: HostCapabilityBoundary = phase4HostCapabilityBoundary,
    context: AuthorizationValidationContext,
    evaluationTime: EpochSeconds
) throws -> AuthorizationValidationResult {
    try AuthorizationValidator.validate(
        authorization,
        hostCapabilityBoundary: hostCapabilityBoundary,
        context: context,
        evaluationTime: evaluationTime
    )
}
