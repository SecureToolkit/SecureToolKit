/// Complete immutable binding for one explicit affirmative human confirmation.
///
/// This controlled evidence retains the exact Challenge, Presentation Evidence,
/// Confirmation Authority Evidence, Confirmation identity, response, and
/// explicit interval. It is neither Eligibility nor Authorization, performs no
/// Validation or Consumption, and grants no permission to Execute. Its only
/// production construction path is ``ConfirmationArtifact.construct``.
public struct ConfirmationArtifactBinding: Sendable, Hashable {
    /// Closed Confirmation Artifact Binding representation version.
    public let representationVersion: ConfirmationArtifactBindingVersion
    /// Exact complete controlled Challenge Binding.
    public let challengeBinding: ConfirmationChallengeBinding
    /// Exact Host-supplied Confirmation correlation identity.
    public let confirmationID: ConfirmationID
    /// Exact restricted Confirmation Authority Evidence.
    public let confirmationAuthorityEvidence: ConfirmationAuthorityEvidence
    /// Exact restricted Host Presentation Evidence.
    public let presentationEvidence: ConfirmationPresentationEvidence
    /// Exact explicit affirmative response.
    public let response: ConfirmationResponse
    /// Exact inclusive explicit response time.
    public let confirmedAt: EpochSeconds
    /// Exact exclusive Confirmation expiry time.
    public let confirmationExpiresAt: EpochSeconds

    fileprivate init(
        challengeBinding: ConfirmationChallengeBinding,
        confirmationID: ConfirmationID,
        confirmationAuthorityEvidence: ConfirmationAuthorityEvidence,
        presentationEvidence: ConfirmationPresentationEvidence,
        response: ConfirmationResponse,
        confirmedAt: EpochSeconds,
        confirmationExpiresAt: EpochSeconds
    ) {
        representationVersion = .v1
        self.challengeBinding = challengeBinding
        self.confirmationID = confirmationID
        self.confirmationAuthorityEvidence = confirmationAuthorityEvidence
        self.presentationEvidence = presentationEvidence
        self.response = response
        self.confirmedAt = confirmedAt
        self.confirmationExpiresAt = confirmationExpiresAt
    }
}

/// Immutable controlled evidence of one exact affirmative human confirmation.
///
/// The Artifact contains only its complete exact binding. It has no mutable
/// used or declined state and provides no replay prevention, persistence,
/// Validation, Eligibility, Authorization, Consumption, Execution, trusted
/// time, authenticity, or atomicity. Construction is pure and restricted to
/// ``construct``.
public struct ConfirmationArtifact: Sendable, Hashable {
    /// Closed Confirmation Artifact representation version.
    public let representationVersion: ConfirmationArtifactVersion
    /// Exact complete affirmative Confirmation Artifact Binding.
    public let binding: ConfirmationArtifactBinding

    private init(binding: ConfirmationArtifactBinding) {
        representationVersion = .v1
        self.binding = binding
    }

    /// Constructs one exact affirmative Artifact or no controlled value.
    ///
    /// The Host supplies the exact controlled Challenge, Presentation Evidence,
    /// Authority Evidence, genuine retained boundary, Confirmation identity,
    /// explicit response, and explicit Confirmation interval. The transition
    /// repeats every cross-binding and interval check and reads no clock or
    /// ambient state. `nonAffirmative` returns `confirmationDeclined`; the Host
    /// must retain that terminal workflow result and require a new Challenge for
    /// retry because this package deliberately stores no decline or replay state.
    ///
    /// Validation remains a later pure, non-consuming transition. The Host must
    /// later atomically Consume the final exact binding before keeping Execution
    /// outside this library:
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
        presentationEvidence: ConfirmationPresentationEvidence,
        confirmationAuthorityEvidence: ConfirmationAuthorityEvidence,
        hostCapabilityBoundary: HostCapabilityBoundary,
        confirmationID: ConfirmationID,
        response: ConfirmationResponse,
        confirmedAt: EpochSeconds,
        confirmationExpiresAt: EpochSeconds
    ) throws -> Self {
        let challengeBinding = challenge.binding
        let prospective = challengeBinding.prospectiveAuthorization
        let frozen = prospective.frozenAuthorizationBinding
        let authorityEvidence = confirmationAuthorityEvidence

        guard frozen.hostAuthority.isBound(to: hostCapabilityBoundary),
            presentationEvidence.hostAuthorityDomain == frozen.hostAuthority,
            authorityEvidence.hostAuthorityDomain == frozen.hostAuthority
        else {
            throw Phase7Failure.make(.hostAuthorityMismatch, field: .hostAuthority)
        }
        guard authorityEvidence.role == .confirmationAuthority,
            authorityEvidence.roleAuthority.role == .confirmationAuthority,
            authorityEvidence.roleAuthority.entitlementCeiling == frozen.hostAuthority.scope
        else {
            throw Phase7Failure.make(
                .confirmationAuthorityMismatch,
                field: .confirmationAuthority
            )
        }
        guard let expectedChallengeBinding else {
            throw Phase7Failure.make(.requiredFacilityUnavailable, field: .challenge)
        }
        guard challengeBinding == expectedChallengeBinding else {
            throw Phase7Failure.make(.challengeMismatch, field: .challenge)
        }
        guard presentationEvidence.challengeID == challengeBinding.challengeID,
            authorityEvidence.challengeID == challengeBinding.challengeID
        else {
            throw Phase7Failure.make(.challengeMismatch, field: .challenge)
        }
        guard presentationEvidence.presentationFacts == challengeBinding.presentationFacts,
            authorityEvidence.presentationEvidenceID == presentationEvidence.evidenceID
        else {
            throw Phase7Failure.make(.presentationMismatch, field: .presentation)
        }
        guard presentationEvidence.subjectID == frozen.subjectID,
            authorityEvidence.subjectID == frozen.subjectID
        else {
            throw Phase7Failure.make(.subjectMismatch, field: .subject)
        }
        guard authorityEvidence.tenantID == frozen.tenantID else {
            throw Phase7Failure.make(.tenantMismatch, field: .tenant)
        }
        guard authorityEvidence.sessionBinding == frozen.sessionBinding else {
            throw Phase7Failure.make(.sessionMismatch, field: .session)
        }
        guard authorityEvidence.delegationID == frozen.delegationID else {
            throw Phase7Failure.make(.delegationMismatch, field: .delegation)
        }
        guard response == .affirmative else {
            throw Phase7Failure.make(.confirmationDeclined, field: .response)
        }
        guard authorityEvidence.response == response else {
            throw Phase7Failure.make(.invalidResponse, field: .response)
        }
        guard authorityEvidence.confirmedAt == confirmedAt else {
            throw Phase7Failure.make(.artifactMismatch, field: .artifact)
        }
        guard challengeBinding.permittedResponses == [.affirmative, .nonAffirmative] else {
            throw Phase7Failure.make(.invalidResponse, field: .response)
        }
        guard challengeBinding.challengeIssuedAt <= presentationEvidence.presentedAt,
            presentationEvidence.presentedAt <= confirmedAt,
            confirmedAt <= prospective.lifetime.issuedAt,
            authorityEvidence.authorityIssuedAt <= confirmedAt
        else {
            throw Phase7Failure.make(.invalidTimeOrder, field: .confirmationLifetime)
        }
        guard confirmedAt < challengeBinding.challengeExpiresAt else {
            throw Phase7Failure.make(.challengeExpired, field: .challengeLifetime)
        }
        guard confirmedAt < authorityEvidence.authorityExpiresAt else {
            throw Phase7Failure.make(.confirmationExpired, field: .confirmationLifetime)
        }
        _ = try Phase7TimeArithmetic.challengeDuration(
            issuedAt: challengeBinding.challengeIssuedAt.value,
            expiresAt: challengeBinding.challengeExpiresAt.value
        )
        _ = try Phase7TimeArithmetic.confirmationDuration(
            confirmedAt: confirmedAt.value,
            expiresAt: confirmationExpiresAt.value
        )
        guard prospective.lifetime.expiresAt <= confirmationExpiresAt,
            confirmationExpiresAt <= authorityEvidence.authorityExpiresAt
        else {
            throw Phase7Failure.make(.invalidTimeOrder, field: .confirmationLifetime)
        }

        let binding = ConfirmationArtifactBinding(
            challengeBinding: challengeBinding,
            confirmationID: confirmationID,
            confirmationAuthorityEvidence: authorityEvidence,
            presentationEvidence: presentationEvidence,
            response: response,
            confirmedAt: confirmedAt,
            confirmationExpiresAt: confirmationExpiresAt
        )
        return Self(binding: binding)
    }
}
