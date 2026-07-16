import SecureToolKitCore
import XCTest

final class AuthorizationValidationTests: XCTestCase {
    func testValidationRejectsDifferentHostCapabilityBoundary() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        assertAuthorizationError(.hostAuthorityMismatch) {
            _ = try phase6Validate(
                authorization,
                hostCapabilityBoundary: HostCapabilityBoundary(),
                context: fixture.context(for: authorization),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testExactAuthorizationValidates() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let result = try phase6Validate(
            authorization,
            context: fixture.context(for: authorization),
            evaluationTime: phase4Time(104)
        )
        XCTAssertEqual(result.reference.authorizationID, authorization.id)
    }

    func testValidationReturnsAtomicSingleUseContract() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let result = try phase6Validate(
            authorization,
            context: fixture.context(for: authorization),
            evaluationTime: phase4Time(104)
        )
        XCTAssertEqual(result.consumptionContract, .atomicSingleUseRequired)
    }

    func testValidationBindsExplicitValidationTime() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let result = try phase6Validate(
            authorization,
            context: fixture.context(for: authorization),
            evaluationTime: phase4Time(103)
        )
        XCTAssertEqual(result.validatedAt, try phase4Time(103))
    }

    func testValidationAtIssueTimeSucceeds() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        XCTAssertNoThrow(
            try phase6Validate(
                authorization,
                context: fixture.context(for: authorization),
                evaluationTime: phase4Time(100)
            ))
    }

    func testValidationBeforeIssueTimeFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        assertAuthorizationError(.futureAuthorization) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization),
                evaluationTime: phase4Time(99)
            )
        }
    }

    func testValidationAtExpiryFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        assertAuthorizationError(.expiredAuthorization) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization),
                evaluationTime: phase4Time(105)
            )
        }
    }

    func testValidationAfterExpiryFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        assertAuthorizationError(.expiredAuthorization) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization),
                evaluationTime: phase4Time(106)
            )
        }
    }

    func testPolicyDecisionMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let other = try Phase6Fixture(rules: [phase5Rule(id: "other-rule")])
        assertAuthorizationError(.policyMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization, policyDecision: other.decision),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testEvaluationInputMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let other = try Phase6Fixture(session: .sessionIndependent)
        assertAuthorizationError(.evaluationMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(
                    for: authorization, evaluationInput: other.evaluationInput),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testCanonicalRequestMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let other = try makeCanonicalPhase3Request(
            arguments: makePhase3Arguments(memo: "different"))
        assertAuthorizationError(.canonicalRequestMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization, canonicalRequest: other),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testToolDefinitionMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let other = try makeDefinition(title: "Different title")
        assertAuthorizationError(.toolMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization, toolDefinition: other),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testRegistrySnapshotMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let other = try makeInitialSnapshot(
            definitions: [fixture.phase4.lookup.definition],
            snapshotID: "other-registry"
        )
        assertAuthorizationError(.registryMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization, registrySnapshot: other),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testPolicySnapshotMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let other = try phase5Snapshot(id: PolicySnapshotID(validating: "other-policy-snapshot"))
        assertAuthorizationError(.policyMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization, policySnapshot: other),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testSubjectMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        assertAuthorizationError(.subjectMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(
                    for: authorization, subjectID: SubjectID(rawValue: "other")),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testTenantMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        assertAuthorizationError(.tenantMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization, tenantID: TenantID(rawValue: "other")),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testSessionMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        assertAuthorizationError(.sessionMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization, sessionBinding: .sessionIndependent),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testDelegationMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let context = AuthorizationValidationContext(
            authorizationID: authorization.id,
            version: authorization.version,
            generation: authorization.generation,
            policyDecision: authorization.binding.policyDecision,
            evaluationInput: authorization.binding.evaluationInput,
            canonicalRequest: authorization.binding.canonicalRequest,
            toolDefinition: authorization.binding.toolDefinition,
            registrySnapshot: authorization.binding.registrySnapshot,
            policySnapshot: authorization.binding.policySnapshot,
            subjectID: authorization.binding.subjectID,
            tenantID: authorization.binding.tenantID,
            sessionBinding: authorization.binding.sessionBinding,
            delegationID: try DelegationID(validating: "other-delegation"),
            scope: try AuthorizationScopeClaim(
                capabilities: authorization.scope.capabilities,
                resources: authorization.scope.resources
            ),
            lifetime: AuthorizationLifetimeExpectation(
                issuedAt: authorization.lifetime.issuedAt,
                expiresAt: authorization.lifetime.expiresAt,
                maximumLifetimeSeconds: authorization.lifetime.maximumLifetimeSeconds
            ),
            replayID: authorization.replay.replayID,
            consumptionID: authorization.replay.consumptionID
        )
        assertAuthorizationError(.delegationMismatch) {
            _ = try phase6Validate(
                authorization,
                context: context,
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testCapabilityMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let scope = try AuthorizationScopeClaim(
            capabilities: [], resources: authorization.scope.resources)
        assertAuthorizationError(.capabilityMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization, scope: scope),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testResourceMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let scope = try AuthorizationScopeClaim(
            capabilities: authorization.scope.capabilities, resources: [])
        assertAuthorizationError(.resourceMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization, scope: scope),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testLifetimeExpectationMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let lifetime = AuthorizationLifetimeExpectation(
            issuedAt: try phase4Time(100),
            expiresAt: try phase4Time(104),
            maximumLifetimeSeconds: 10
        )
        assertAuthorizationError(.invalidLifetime) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(for: authorization, lifetime: lifetime),
                evaluationTime: phase4Time(103)
            )
        }
    }

    func testReplayIdentityMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        assertAuthorizationError(.invalidReplayIdentity) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(
                    for: authorization,
                    replayID: AuthorizationReplayID(validating: "other-replay")
                ),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testConsumptionIdentityMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        assertAuthorizationError(.consumptionMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(
                    for: authorization,
                    consumptionID: AuthorizationConsumptionID(validating: "other-consumption")
                ),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testGenerationMismatchFails() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        assertAuthorizationError(.generationMismatch) {
            _ = try phase6Validate(
                authorization,
                context: fixture.context(
                    for: authorization, generation: AuthorizationGeneration(2)),
                evaluationTime: phase4Time(104)
            )
        }
    }

    func testRepeatedValidationDoesNotConsume() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let context = try fixture.context(for: authorization)
        let first = try phase6Validate(
            authorization, context: context, evaluationTime: phase4Time(104))
        let second = try phase6Validate(
            authorization, context: context, evaluationTime: phase4Time(104))
        XCTAssertEqual(first, second)
    }

    func testValidationIsDeterministic() throws {
        let fixture = try Phase6Fixture()
        let authorization = try fixture.authorization()
        let context = try fixture.context(for: authorization)
        XCTAssertEqual(
            try phase6Validate(
                authorization, context: context, evaluationTime: phase4Time(104)),
            try phase6Validate(
                authorization, context: context, evaluationTime: phase4Time(104))
        )
    }
}
