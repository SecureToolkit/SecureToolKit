/// Immutable Host-controlled evidence that one exact Challenge was presented.
///
/// This value is a minimum integration claim. It proves neither honest pixels
/// nor human comprehension, carries no response or Confirmation Authority, and
/// grants no Authorization, Consumption, or Execution authority. Its only
/// production construction path is ``construct``. The retained
/// ``hostAuthorityDomain`` is the opaque in-process Host capability identity;
/// it is compared by reference identity, never by descriptive data.
public struct ConfirmationPresentationEvidence: Sendable, Hashable {
    /// Closed Presentation Evidence representation version.
    public let representationVersion: ConfirmationPresentationEvidenceVersion
    /// Exact Host-supplied Presentation Evidence identity.
    public let evidenceID: ConfirmationPresentationEvidenceID
    /// Exact identity of the presented controlled Challenge.
    public let challengeID: ConfirmationChallengeID
    /// Exact complete facts presented from the Challenge Binding.
    public let presentationFacts: ConfirmationPresentationFacts
    /// Exact authenticated subject to whom presentation occurred.
    public let subjectID: SubjectID
    /// Exact opaque Host authority domain retained by the presentation path.
    public let hostAuthorityDomain: HostAuthority
    /// Explicit Host-supplied presentation time.
    public let presentedAt: EpochSeconds
    /// Closed assertion that every required fact was presented.
    public let completeness: ConfirmationPresentationCompleteness
    /// Closed assertion that the exact binary interaction was presented.
    public let interaction: ConfirmationPresentationInteraction

    private init(
        evidenceID: ConfirmationPresentationEvidenceID,
        challengeID: ConfirmationChallengeID,
        presentationFacts: ConfirmationPresentationFacts,
        subjectID: SubjectID,
        hostAuthorityDomain: HostAuthority,
        presentedAt: EpochSeconds,
        completeness: ConfirmationPresentationCompleteness,
        interaction: ConfirmationPresentationInteraction
    ) {
        representationVersion = .v1
        self.evidenceID = evidenceID
        self.challengeID = challengeID
        self.presentationFacts = presentationFacts
        self.subjectID = subjectID
        self.hostAuthorityDomain = hostAuthorityDomain
        self.presentedAt = presentedAt
        self.completeness = completeness
        self.interaction = interaction
    }

    /// Constructs exact Presentation Evidence or returns no controlled value.
    ///
    /// The restricted Host integration supplies the controlled Challenge, its
    /// exact presented identity and facts, the authenticated subject, the
    /// genuine retained Host boundary, and explicit presentation facts. The
    /// transition reconstructs the Challenge through the genuine-boundary path,
    /// rejects every substitution, and reads no clock or ambient state.
    ///
    /// Validation remains pure and non-consuming. This evidence is not a human
    /// response, Confirmation Authority, Authorization, replay prevention, or
    /// permission to Execute. The Host must later obtain genuine Confirmation
    /// Authority and atomically Consume the final exact binding before keeping
    /// Execution outside this library:
    ///
    /// ```text
    /// 1. freeze input; 2. evaluate Policy; 3. derive Requirement;
    /// 4. construct prospective binding; 5. derive Presentation Facts;
    /// 6. construct Challenge; 7. present exact facts and collect response;
    /// 8. construct affirmative Artifact; 9. validate to Eligibility;
    /// 10. repeat issuance checks; 11. construct Phase 7 Authorization;
    /// 12. construct final Consumption binding; 13. validate Authorization;
    /// 14. Host atomically consumes once; 15. Host may then execute.
    /// ```
    public static func construct(
        challenge: ConfirmationChallenge,
        expectedChallengeBinding: ConfirmationChallengeBinding?,
        evidenceID: ConfirmationPresentationEvidenceID,
        challengeID: ConfirmationChallengeID,
        presentationFacts: ConfirmationPresentationFacts,
        subjectID: SubjectID,
        hostAuthorityDomain: HostCapabilityBoundary,
        presentedAt: EpochSeconds,
        completeness: ConfirmationPresentationCompleteness,
        interaction: ConfirmationPresentationInteraction,
        authorizationID: Phase7AuthorizationID,
        authorizationGeneration: UInt64,
        registrySnapshot: ToolRegistrySnapshot,
        policySnapshot: PolicySnapshot,
        authorizationIssuedAt: EpochSeconds,
        authorizationLifetimeRequest: AuthorizationLifetimeRequest,
        replayID: Phase7ReplayID,
        consumptionID: Phase7ConsumptionID
    ) throws -> Self {
        let binding = challenge.binding
        guard let expectedChallengeBinding else {
            throw Phase7Failure.make(.requiredFacilityUnavailable, field: .challenge)
        }
        guard binding == expectedChallengeBinding else {
            let reason: Phase7FailureReason =
                binding.challengeID == expectedChallengeBinding.challengeID
                ? .challengeMismatch : .independentExpectationMismatch
            throw Phase7Failure.make(reason, field: .challenge)
        }
        let reconstructed = try ConfirmationChallenge.construct(
            requirement: binding.requirement,
            prospectiveAuthorization: binding.prospectiveAuthorization,
            presentationFacts: binding.presentationFacts,
            challengeID: binding.challengeID,
            challengeIssuedAt: binding.challengeIssuedAt,
            challengeExpiresAt: binding.challengeExpiresAt,
            hostCapabilityBoundary: hostAuthorityDomain,
            authorizationID: authorizationID,
            authorizationGeneration: authorizationGeneration,
            registrySnapshot: registrySnapshot,
            policySnapshot: policySnapshot,
            authorizationIssuedAt: authorizationIssuedAt,
            authorizationLifetimeRequest: authorizationLifetimeRequest,
            replayID: replayID,
            consumptionID: consumptionID
        )
        guard reconstructed == challenge else {
            throw Phase7Failure.make(.challengeMismatch, field: .challenge)
        }
        guard challengeID == binding.challengeID else {
            throw Phase7Failure.make(.challengeMismatch, field: .challenge)
        }
        guard presentationFacts == binding.presentationFacts else {
            throw Phase7Failure.make(.presentationMismatch, field: .presentation)
        }
        guard subjectID == binding.prospectiveAuthorization.frozenAuthorizationBinding.subjectID
        else {
            throw Phase7Failure.make(.subjectMismatch, field: .subject)
        }
        guard completeness == .allRequiredFieldsPresented,
            interaction == .explicitBinaryChoice
        else {
            throw Phase7Failure.make(.presentationMismatch, field: .presentation)
        }
        guard presentedAt >= binding.challengeIssuedAt else {
            throw Phase7Failure.make(.invalidTimeOrder, field: .challengeLifetime)
        }
        guard presentedAt < binding.challengeExpiresAt else {
            throw Phase7Failure.make(.challengeExpired, field: .challengeLifetime)
        }
        try validateRetainedIntervals(binding, at: presentedAt)

        return Self(
            evidenceID: evidenceID,
            challengeID: challengeID,
            presentationFacts: presentationFacts,
            subjectID: subjectID,
            hostAuthorityDomain: binding.prospectiveAuthorization.frozenAuthorizationBinding
                .hostAuthority,
            presentedAt: presentedAt,
            completeness: completeness,
            interaction: interaction
        )
    }

    private static func validateRetainedIntervals(
        _ binding: ConfirmationChallengeBinding,
        at presentedAt: EpochSeconds
    ) throws {
        let input = binding.prospectiveAuthorization.frozenAuthorizationBinding.evaluationInput
        let intervals =
            [input.intent.validity, input.securityContext.validity]
            + input.attestations.map(\.validity)
        guard intervals.allSatisfy({ presentedAt >= $0.notBefore && presentedAt < $0.expiresAt })
        else {
            throw Phase7Failure.make(.freshnessInvalid, field: .freshness)
        }
    }
}

/// An explicitly configured, least-authority Host capability for confirmation facts.
///
/// This value is distinct from Phase 4 Authentication Authority. It can be
/// established only from a retained Host authority and the exact opaque Host
/// capability boundary to which that authority is already bound. Establishment
/// performs no authentication, authority inference, or reconstruction from
/// identifiers, sessions, Challenges, presentation evidence, or Model output.
/// The Host must restrict this operation to authenticated configuration code.
public struct ConfirmationAuthority: Sendable, Hashable {
    /// The sole Phase 7 role authorized by this capability.
    public let role: ConfirmationAuthorityRole
    /// Exact immutable capability and resource entitlement ceiling.
    public let entitlementCeiling: HostAuthorityScope
    private let hostAuthorityDomain: HostAuthority

    private init(hostAuthorityDomain: HostAuthority) {
        role = .confirmationAuthority
        entitlementCeiling = hostAuthorityDomain.scope
        self.hostAuthorityDomain = hostAuthorityDomain
    }

    /// Explicitly establishes a restricted Confirmation Authority capability.
    ///
    /// The supplied Host authority must already belong to the supplied exact
    /// boundary. A parallel boundary rejects even when every descriptive value
    /// is equal. This capability grants neither Authorization nor Execution.
    public static func establish(
        hostAuthorityDomain: HostAuthority,
        hostCapabilityBoundary: HostCapabilityBoundary
    ) throws -> Self {
        guard hostAuthorityDomain.isBound(to: hostCapabilityBoundary) else {
            throw Phase7Failure.make(.hostAuthorityMismatch, field: .hostAuthority)
        }
        return Self(hostAuthorityDomain: hostAuthorityDomain)
    }

    fileprivate func isBound(to hostCapabilityBoundary: HostCapabilityBoundary) -> Bool {
        hostAuthorityDomain.isBound(to: hostCapabilityBoundary)
    }
}

/// Immutable evidence of one exact authenticated affirmative confirmation act.
///
/// Construction requires a genuine explicitly configured
/// ``ConfirmationAuthority``. Authentication Authority, Model output,
/// identifiers, session state, Challenge content, and Presentation Evidence
/// cannot create or substitute for that capability. This evidence is not a
/// Confirmation Artifact, Eligibility, Authorization, Validation result,
/// Consumption record, or permission to Execute.
public struct ConfirmationAuthorityEvidence: Sendable, Hashable {
    /// Closed Authority Evidence representation version.
    public let representationVersion: ConfirmationAuthorityEvidenceVersion
    /// Exact Host-supplied Authority Evidence identity.
    public let evidenceID: ConfirmationAuthorityEvidenceID
    /// Closed core-owned Confirmation Authority role.
    public let role: ConfirmationAuthorityRole
    /// Exact independently retained attenuated Confirmation Authority.
    public let roleAuthority: ConfirmationAuthority
    /// Exact opaque Host authority domain from the prospective binding.
    public let hostAuthorityDomain: HostAuthority
    /// Exact authenticated confirmer.
    public let subjectID: SubjectID
    /// Exact tenant boundary.
    public let tenantID: TenantID
    /// Exact session or explicit session-independent state.
    public let sessionBinding: SecuritySessionBinding
    /// Exact inherited optional delegation state.
    public let delegationID: DelegationID?
    /// Exact Challenge identity to which the response was bound.
    public let challengeID: ConfirmationChallengeID
    /// Exact Presentation Evidence identity for the presented Challenge.
    public let presentationEvidenceID: ConfirmationPresentationEvidenceID
    /// Exact explicit affirmative response.
    public let response: ConfirmationResponse
    /// Exact explicit response time.
    public let confirmedAt: EpochSeconds
    /// Inclusive Authority Evidence issue time.
    public let authorityIssuedAt: EpochSeconds
    /// Exclusive Authority Evidence expiry time.
    public let authorityExpiresAt: EpochSeconds

    private init(
        evidenceID: ConfirmationAuthorityEvidenceID,
        roleAuthority: ConfirmationAuthority,
        hostAuthorityDomain: HostAuthority,
        subjectID: SubjectID,
        tenantID: TenantID,
        sessionBinding: SecuritySessionBinding,
        delegationID: DelegationID?,
        challengeID: ConfirmationChallengeID,
        presentationEvidenceID: ConfirmationPresentationEvidenceID,
        response: ConfirmationResponse,
        confirmedAt: EpochSeconds,
        authorityIssuedAt: EpochSeconds,
        authorityExpiresAt: EpochSeconds
    ) {
        representationVersion = .v1
        self.evidenceID = evidenceID
        role = .confirmationAuthority
        self.roleAuthority = roleAuthority
        self.hostAuthorityDomain = hostAuthorityDomain
        self.subjectID = subjectID
        self.tenantID = tenantID
        self.sessionBinding = sessionBinding
        self.delegationID = delegationID
        self.challengeID = challengeID
        self.presentationEvidenceID = presentationEvidenceID
        self.response = response
        self.confirmedAt = confirmedAt
        self.authorityIssuedAt = authorityIssuedAt
        self.authorityExpiresAt = authorityExpiresAt
    }

    /// Constructs exact Confirmation Authority Evidence or no controlled value.
    ///
    /// The operation is pure, deterministic, and non-consuming. The Host
    /// supplies the exact controlled Challenge and Presentation Evidence,
    /// independently retained restricted Confirmation Authority, genuine Host
    /// boundary, exact identity tuple, explicit affirmative response, and all
    /// explicit times. No clock or ambient state is read.
    public static func construct(
        challenge: ConfirmationChallenge,
        expectedChallengeBinding: ConfirmationChallengeBinding?,
        presentationEvidence: ConfirmationPresentationEvidence,
        confirmationAuthority: ConfirmationAuthority?,
        hostCapabilityBoundary: HostCapabilityBoundary,
        evidenceID: ConfirmationAuthorityEvidenceID,
        subjectID: SubjectID,
        tenantID: TenantID,
        sessionBinding: SecuritySessionBinding,
        delegationID: DelegationID?,
        challengeID: ConfirmationChallengeID,
        presentationEvidenceID: ConfirmationPresentationEvidenceID,
        response: ConfirmationResponse,
        confirmedAt: EpochSeconds,
        authorityIssuedAt: EpochSeconds,
        authorityExpiresAt: EpochSeconds
    ) throws -> Self {
        let binding = challenge.binding
        let prospective = binding.prospectiveAuthorization
        let frozen = prospective.frozenAuthorizationBinding

        guard let confirmationAuthority else {
            throw Phase7Failure.make(
                .confirmationAuthorityMissing,
                field: .confirmationAuthority
            )
        }
        guard frozen.hostAuthority.isBound(to: hostCapabilityBoundary),
            confirmationAuthority.isBound(to: hostCapabilityBoundary),
            presentationEvidence.hostAuthorityDomain == frozen.hostAuthority
        else {
            throw Phase7Failure.make(.hostAuthorityMismatch, field: .hostAuthority)
        }
        guard confirmationAuthority.role == .confirmationAuthority,
            confirmationAuthority.entitlementCeiling == frozen.hostAuthority.scope
        else {
            throw Phase7Failure.make(
                .confirmationAuthorityMismatch,
                field: .confirmationAuthority
            )
        }
        guard let expectedChallengeBinding else {
            throw Phase7Failure.make(.requiredFacilityUnavailable, field: .challenge)
        }
        guard binding == expectedChallengeBinding else {
            let reason: Phase7FailureReason =
                binding.challengeID == expectedChallengeBinding.challengeID
                ? .challengeMismatch : .independentExpectationMismatch
            throw Phase7Failure.make(reason, field: .challenge)
        }
        guard presentationEvidence.challengeID == binding.challengeID,
            challengeID == binding.challengeID
        else {
            throw Phase7Failure.make(.challengeMismatch, field: .challenge)
        }
        guard presentationEvidence.presentationFacts == binding.presentationFacts,
            presentationEvidenceID == presentationEvidence.evidenceID
        else {
            throw Phase7Failure.make(.presentationMismatch, field: .presentation)
        }
        guard subjectID == frozen.subjectID, presentationEvidence.subjectID == subjectID else {
            throw Phase7Failure.make(.subjectMismatch, field: .subject)
        }
        guard tenantID == frozen.tenantID else {
            throw Phase7Failure.make(.tenantMismatch, field: .tenant)
        }
        guard sessionBinding == frozen.sessionBinding else {
            throw Phase7Failure.make(.sessionMismatch, field: .session)
        }
        guard delegationID == frozen.delegationID else {
            throw Phase7Failure.make(.delegationMismatch, field: .delegation)
        }
        guard response == .affirmative else {
            throw Phase7Failure.make(.invalidResponse, field: .response)
        }
        guard confirmedAt >= presentationEvidence.presentedAt,
            confirmedAt >= binding.challengeIssuedAt,
            confirmedAt <= prospective.lifetime.issuedAt,
            authorityIssuedAt <= confirmedAt
        else {
            throw Phase7Failure.make(.invalidTimeOrder, field: .confirmationLifetime)
        }
        guard confirmedAt < binding.challengeExpiresAt else {
            throw Phase7Failure.make(.challengeExpired, field: .challengeLifetime)
        }
        guard confirmedAt < authorityExpiresAt else {
            throw Phase7Failure.make(.confirmationExpired, field: .confirmationLifetime)
        }
        try validateAuthorityRetainedIntervals(binding, at: confirmedAt)

        return Self(
            evidenceID: evidenceID,
            roleAuthority: confirmationAuthority,
            hostAuthorityDomain: frozen.hostAuthority,
            subjectID: subjectID,
            tenantID: tenantID,
            sessionBinding: sessionBinding,
            delegationID: delegationID,
            challengeID: challengeID,
            presentationEvidenceID: presentationEvidenceID,
            response: response,
            confirmedAt: confirmedAt,
            authorityIssuedAt: authorityIssuedAt,
            authorityExpiresAt: authorityExpiresAt
        )
    }

    private static func validateAuthorityRetainedIntervals(
        _ binding: ConfirmationChallengeBinding,
        at confirmedAt: EpochSeconds
    ) throws {
        let input = binding.prospectiveAuthorization.frozenAuthorizationBinding.evaluationInput
        let intervals =
            [input.intent.validity, input.securityContext.validity]
            + input.attestations.map(\.validity)
        guard intervals.allSatisfy({ confirmedAt >= $0.notBefore && confirmedAt < $0.expiresAt })
        else {
            throw Phase7Failure.make(.freshnessInvalid, field: .freshness)
        }
    }
}
