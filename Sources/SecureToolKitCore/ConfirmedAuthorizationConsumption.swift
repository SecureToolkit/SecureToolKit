/// Complete non-circular binding for future Host-owned atomic Consumption.
///
/// This immutable controlled evidence is constructed only after its complete
/// Phase 7 Authorization exists. It is not a receipt, reservation, replay
/// record, proof of single use, Validation result, Consumption, or Execution.
public struct Phase7AuthorizationConsumptionBinding: Sendable, Hashable {
    /// Closed final-binding representation version.
    public let representationVersion: Phase7AuthorizationConsumptionBindingVersion
    /// Exact complete Phase 7 Authorization that precedes this binding.
    public let authorization: Phase7Authorization
    /// Exact complete prospective Authorization binding.
    public let prospectiveAuthorization: ProspectiveAuthorizationBinding
    /// Exact repeated frozen Phase 1–6 Authorization Binding.
    public let frozenAuthorizationBinding: AuthorizationBinding
    /// Exact repeated Confirmation Requirement.
    public let requirement: ConfirmationRequirement
    /// Exact repeated complete Challenge Binding.
    public let challengeBinding: ConfirmationChallengeBinding
    /// Exact repeated complete affirmative Artifact Binding.
    public let artifactBinding: ConfirmationArtifactBinding
    /// Exact repeated replay correlation identity.
    public let replayID: Phase7ReplayID
    /// Exact repeated future Consumption correlation identity.
    public let consumptionID: Phase7ConsumptionID
    /// Mandatory declarative Host atomic single-use contract.
    public let consumptionContract: Phase7ConsumptionContract

    private init(
        authorization: Phase7Authorization,
        prospectiveAuthorization: ProspectiveAuthorizationBinding,
        frozenAuthorizationBinding: AuthorizationBinding,
        requirement: ConfirmationRequirement,
        challengeBinding: ConfirmationChallengeBinding,
        artifactBinding: ConfirmationArtifactBinding,
        replayID: Phase7ReplayID,
        consumptionID: Phase7ConsumptionID
    ) {
        representationVersion = .v1
        self.authorization = authorization
        self.prospectiveAuthorization = prospectiveAuthorization
        self.frozenAuthorizationBinding = frozenAuthorizationBinding
        self.requirement = requirement
        self.challengeBinding = challengeBinding
        self.artifactBinding = artifactBinding
        self.replayID = replayID
        self.consumptionID = consumptionID
        consumptionContract = .atomicSingleUseRequired
    }

    fileprivate static func construct(
        authorization: Phase7Authorization,
        prospectiveAuthorization: ProspectiveAuthorizationBinding,
        frozenAuthorizationBinding: AuthorizationBinding,
        requirement: ConfirmationRequirement,
        challengeBinding: ConfirmationChallengeBinding,
        artifactBinding: ConfirmationArtifactBinding,
        replayID: Phase7ReplayID,
        consumptionID: Phase7ConsumptionID,
        hostCapabilityBoundary: HostCapabilityBoundary
    ) throws -> Self {
        guard authorization.binding.hostAuthority.isBound(to: hostCapabilityBoundary),
            prospectiveAuthorization.frozenAuthorizationBinding.hostAuthority.isBound(
                to: hostCapabilityBoundary
            ),
            authorization.binding.policySnapshot.isBound(to: hostCapabilityBoundary)
        else {
            throw Phase7Failure.make(.hostAuthorityMismatch, field: .hostAuthority)
        }

        guard authorization.id == prospectiveAuthorization.authorizationID,
            authorization.representationVersion
                == prospectiveAuthorization.authorizationVersion,
            authorization.generation == prospectiveAuthorization.authorizationGeneration,
            authorization.binding == prospectiveAuthorization.frozenAuthorizationBinding,
            authorization.scope == prospectiveAuthorization.effectiveScope,
            authorization.lifetime == prospectiveAuthorization.lifetime,
            authorization.freshness == prospectiveAuthorization.freshness,
            authorization.replay.replayID == prospectiveAuthorization.replayID,
            authorization.replay.consumptionID == prospectiveAuthorization.consumptionID,
            authorization.replay.consumptionContract
                == prospectiveAuthorization.consumptionContract
        else {
            throw Phase7Failure.make(
                .prospectiveAuthorizationMismatch,
                field: .prospectiveAuthorization
            )
        }

        guard frozenAuthorizationBinding == authorization.binding,
            frozenAuthorizationBinding == prospectiveAuthorization.frozenAuthorizationBinding
        else {
            throw Phase7Failure.make(
                .independentExpectationMismatch,
                field: .prospectiveAuthorization
            )
        }
        guard requirement == authorization.confirmation.requirement,
            requirement == challengeBinding.requirement
        else {
            throw Phase7Failure.make(
                .independentExpectationMismatch,
                field: .requirement
            )
        }
        guard challengeBinding == authorization.confirmation.challengeBinding,
            challengeBinding.prospectiveAuthorization == prospectiveAuthorization,
            artifactBinding.challengeBinding == challengeBinding
        else {
            throw Phase7Failure.make(.challengeMismatch, field: .challenge)
        }
        guard artifactBinding == authorization.confirmation.artifactBinding,
            artifactBinding.response == .affirmative,
            artifactBinding.confirmationAuthorityEvidence.response == .affirmative
        else {
            throw Phase7Failure.make(.artifactMismatch, field: .artifact)
        }
        guard replayID == authorization.replay.replayID,
            replayID == prospectiveAuthorization.replayID
        else {
            throw Phase7Failure.make(.consumptionBindingMismatch, field: .replayIdentity)
        }
        guard consumptionID == authorization.replay.consumptionID,
            consumptionID == prospectiveAuthorization.consumptionID
        else {
            throw Phase7Failure.make(
                .consumptionBindingMismatch,
                field: .consumptionIdentity
            )
        }
        guard authorization.replay.consumptionContract == .atomicSingleUseRequired,
            prospectiveAuthorization.consumptionContract == .atomicSingleUseRequired
        else {
            throw Phase7Failure.make(
                .consumptionBindingMismatch,
                field: .consumptionBinding
            )
        }

        return Self(
            authorization: authorization,
            prospectiveAuthorization: prospectiveAuthorization,
            frozenAuthorizationBinding: frozenAuthorizationBinding,
            requirement: requirement,
            challengeBinding: challengeBinding,
            artifactBinding: artifactBinding,
            replayID: replayID,
            consumptionID: consumptionID
        )
    }
}

/// Complete controlled Phase 7 confirmed-issuance evidence.
///
/// The output carries one unchanged Authorization and its exact future Host
/// Consumption Binding. It performs no Validation, reservation, replay check,
/// Consumption, I/O, or Execution and grants no protected side effect.
public struct Phase7IssuanceOutput: Sendable, Hashable {
    /// Closed issuance-output representation version.
    public let representationVersion: Phase7IssuanceOutputVersion
    /// Exact unchanged Phase 7 Authorization.
    public let authorization: Phase7Authorization
    /// Exact final non-circular Consumption Binding.
    public let consumptionBinding: Phase7AuthorizationConsumptionBinding

    private init(
        authorization: Phase7Authorization,
        consumptionBinding: Phase7AuthorizationConsumptionBinding
    ) {
        representationVersion = .v1
        self.authorization = authorization
        self.consumptionBinding = consumptionBinding
    }

    /// Constructs the final binding and complete issuance output atomically.
    ///
    /// The Host supplies the already-controlled Authorization, every exact
    /// independently retained repeated value, and the genuine opaque boundary.
    /// The transition compares complete typed equality and returns one complete
    /// output or no output. It reads no clock and provides no storage,
    /// authenticity, replay prevention, atomicity, Consumption, or Execution.
    ///
    /// ```text
    /// 1. freeze input; 2. evaluate Policy; 3. derive Requirement;
    /// 4. construct prospective binding; 5. derive Presentation Facts;
    /// 6. construct Challenge; 7. present and collect an explicit response;
    /// 8. construct affirmative Artifact; 9. validate to Eligibility;
    /// 10. repeat issuance checks; 11. construct Phase 7 Authorization;
    /// 12. construct final Consumption binding; 13. validate Authorization;
    /// 14. Host atomically consumes once; 15. Host may then execute.
    /// ```
    public static func construct(
        authorization: Phase7Authorization,
        prospectiveAuthorization: ProspectiveAuthorizationBinding,
        frozenAuthorizationBinding: AuthorizationBinding,
        requirement: ConfirmationRequirement,
        challengeBinding: ConfirmationChallengeBinding,
        artifactBinding: ConfirmationArtifactBinding,
        replayID: Phase7ReplayID,
        consumptionID: Phase7ConsumptionID,
        hostCapabilityBoundary: HostCapabilityBoundary
    ) throws -> Self {
        let binding = try Phase7AuthorizationConsumptionBinding.construct(
            authorization: authorization,
            prospectiveAuthorization: prospectiveAuthorization,
            frozenAuthorizationBinding: frozenAuthorizationBinding,
            requirement: requirement,
            challengeBinding: challengeBinding,
            artifactBinding: artifactBinding,
            replayID: replayID,
            consumptionID: consumptionID,
            hostCapabilityBoundary: hostCapabilityBoundary
        )
        return Self(authorization: authorization, consumptionBinding: binding)
    }
}
