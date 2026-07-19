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
