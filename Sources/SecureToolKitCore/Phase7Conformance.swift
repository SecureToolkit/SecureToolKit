/// Immutable verification of the completed Phase 7 lifecycle ordering.
///
/// This value is descriptive conformance evidence only. It grants no authority,
/// validates no artifact for Host use, and performs no Consumption or Execution.
public struct Phase7LifecycleVerification: Sendable, Hashable {
    /// All twelve completed verification stages were supplied.
    public let hasEveryCompletedStage: Bool
    /// Every stage is bound to its exact immediate prerequisite.
    public let hasExactForwardDependencies: Bool
    /// No completed artifact contains a backward or circular dependency.
    public let isAcyclic: Bool
    /// Controlled artifacts remain reachable only through their established paths.
    public let hasControlledConstruction: Bool

    fileprivate init(
        hasEveryCompletedStage: Bool,
        hasExactForwardDependencies: Bool,
        isAcyclic: Bool,
        hasControlledConstruction: Bool
    ) {
        self.hasEveryCompletedStage = hasEveryCompletedStage
        self.hasExactForwardDependencies = hasExactForwardDependencies
        self.isAcyclic = isAcyclic
        self.hasControlledConstruction = hasControlledConstruction
    }
}

/// Deterministic non-authoritative result of Phase 7 conformance verification.
///
/// The result reports typed lifecycle consistency only. It is not a protocol
/// artifact, Authorization, Host Validation result, Consumption record, or
/// permission to execute.
public struct Phase7ConformanceResult: Sendable, Hashable {
    /// Detailed lifecycle verification.
    public let lifecycle: Phase7LifecycleVerification
    /// Every closed representation and semantic version is exactly v1.
    public let versionsAreExact: Bool
    /// Frozen canonicalization remains v1 at the bound request.
    public let canonicalizationIsV1: Bool
    /// The independent Validation model and final binding agree exactly.
    public let independentBindingsAreExact: Bool
    /// True only when every verification condition succeeds.
    public let isConforming: Bool

    fileprivate init(
        lifecycle: Phase7LifecycleVerification,
        versionsAreExact: Bool,
        canonicalizationIsV1: Bool,
        independentBindingsAreExact: Bool
    ) {
        self.lifecycle = lifecycle
        self.versionsAreExact = versionsAreExact
        self.canonicalizationIsV1 = canonicalizationIsV1
        self.independentBindingsAreExact = independentBindingsAreExact
        isConforming =
            lifecycle.hasEveryCompletedStage
            && lifecycle.hasExactForwardDependencies
            && lifecycle.isAcyclic
            && lifecycle.hasControlledConstruction
            && versionsAreExact
            && canonicalizationIsV1
            && independentBindingsAreExact
    }
}

/// Pure verification over already-completed Phase 7 lifecycle artifacts.
///
/// This namespace creates no lifecycle artifact, changes no Validation rule,
/// reads no clock, and owns no mutable or hidden state.
public enum Phase7ConformanceValidator: Sendable {
    /// Verifies exact typed continuity without authorizing or validating for Host use.
    ///
    /// Equal inputs always produce an equal result. The operation performs no
    /// I/O, serialization, persistence, networking, reservation, Consumption,
    /// or Execution. Canonicalization v1 remains the frozen request
    /// canonicalization and is not extended to Phase 7 records.
    public static func verify(
        requirement: ConfirmationRequirement,
        prospectiveAuthorization: ProspectiveAuthorizationBinding,
        presentationFacts: ConfirmationPresentationFacts,
        challenge: ConfirmationChallenge,
        presentationEvidence: ConfirmationPresentationEvidence,
        confirmationAuthorityEvidence: ConfirmationAuthorityEvidence,
        artifact: ConfirmationArtifact,
        eligibility: ConfirmedIssuanceEligibility,
        authorization: Phase7Authorization,
        finalConsumptionBinding: Phase7AuthorizationConsumptionBinding,
        issuanceOutput: Phase7IssuanceOutput,
        authorizationValidation: Phase7AuthorizationValidationResult
    ) -> Phase7ConformanceResult {
        let challengeBinding = challenge.binding
        let artifactBinding = artifact.binding
        let reference = authorizationValidation.reference

        let forward =
            challengeBinding.requirement == requirement
            && challengeBinding.prospectiveAuthorization == prospectiveAuthorization
            && challengeBinding.presentationFacts == presentationFacts
            && presentationEvidence.challengeID == challengeBinding.challengeID
            && presentationEvidence.presentationFacts == presentationFacts
            && confirmationAuthorityEvidence.challengeID == challengeBinding.challengeID
            && confirmationAuthorityEvidence.presentationEvidenceID
                == presentationEvidence.evidenceID
            && artifactBinding.challengeBinding == challengeBinding
            && artifactBinding.presentationEvidence == presentationEvidence
            && artifactBinding.confirmationAuthorityEvidence == confirmationAuthorityEvidence
            && eligibility.requirement == requirement
            && eligibility.prospectiveAuthorization == prospectiveAuthorization
            && eligibility.challengeBinding == challengeBinding
            && eligibility.artifactBinding == artifactBinding
            && authorization.confirmation.requirement == requirement
            && authorization.confirmation.challengeBinding == challengeBinding
            && authorization.confirmation.artifactBinding == artifactBinding
            && finalConsumptionBinding.authorization == authorization
            && finalConsumptionBinding.prospectiveAuthorization == prospectiveAuthorization
            && issuanceOutput.authorization == authorization
            && issuanceOutput.consumptionBinding == finalConsumptionBinding
            && reference?.authorizationID == authorization.id
            && reference?.consumptionBinding == finalConsumptionBinding

        let versions =
            requirement.representationVersion == .v1
            && requirement.semanticVersion == .v1
            && prospectiveAuthorization.representationVersion == .v1
            && presentationFacts.representationVersion == .v1
            && challengeBinding.representationVersion == .v1
            && challengeBinding.semanticVersion == .v1
            && challenge.representationVersion == .v1
            && presentationEvidence.representationVersion == .v1
            && confirmationAuthorityEvidence.representationVersion == .v1
            && artifactBinding.representationVersion == .v1
            && artifact.representationVersion == .v1
            && eligibility.representationVersion == .v1
            && eligibility.semanticVersion == .v1
            && authorization.representationVersion == .v1
            && authorization.semanticVersion == .v1
            && finalConsumptionBinding.representationVersion == .v1
            && issuanceOutput.representationVersion == .v1
            && authorizationValidation.representationVersion == .v1
            && reference?.representationVersion == .v1

        let acyclic =
            finalConsumptionBinding.authorization.confirmation.artifactBinding == artifactBinding
            && issuanceOutput.consumptionBinding.authorization == authorization
            && authorizationValidation.outcome == .successful
            && authorizationValidation.failure == nil
            && reference != nil

        let lifecycle = Phase7LifecycleVerification(
            hasEveryCompletedStage: reference != nil,
            hasExactForwardDependencies: forward,
            isAcyclic: acyclic,
            hasControlledConstruction: artifactBinding.response == .affirmative
                && confirmationAuthorityEvidence.response == .affirmative
                && finalConsumptionBinding.consumptionContract == .atomicSingleUseRequired
        )
        let canonicalization =
            authorization.binding.canonicalRequest.canonicalizationVersion == .v1
        let independent =
            reference?.consumptionBinding == finalConsumptionBinding
            && finalConsumptionBinding.frozenAuthorizationBinding == authorization.binding
            && finalConsumptionBinding.requirement == requirement
            && finalConsumptionBinding.challengeBinding == challengeBinding
            && finalConsumptionBinding.artifactBinding == artifactBinding

        return Phase7ConformanceResult(
            lifecycle: lifecycle,
            versionsAreExact: versions,
            canonicalizationIsV1: canonicalization,
            independentBindingsAreExact: independent
        )
    }
}
