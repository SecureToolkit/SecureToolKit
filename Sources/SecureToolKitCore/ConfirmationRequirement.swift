/// Immutable evidence that the exact retained policy decision requires human confirmation.
///
/// A requirement grants no authority and cannot confirm, authorize, consume, or execute an
/// action. It reads no time; all later times and authority must be supplied explicitly by the
/// Host. Validation remains pure and non-consuming. Consumption and Execution remain mandatory
/// Host responsibilities outside this library. The Host must retain this evidence unchanged for
/// later Phase 7 transitions. Construction is restricted to ``derive(from:)``.
public struct ConfirmationRequirement: Sendable, Hashable {
    /// The closed Confirmation Requirement representation version.
    public let representationVersion: ConfirmationRequirementVersion
    /// The closed Phase 7 semantic version.
    public let semanticVersion: Phase7SemanticVersion
    /// The single closed kind produced by the derivation transition.
    public let kind: ConfirmationRequirementKind
    /// The complete original non-authoritative policy decision, preserved unchanged.
    public let policyDecision: PolicyDecision

    private init(policyDecision: PolicyDecision) {
        representationVersion = .v1
        semanticVersion = .v1
        kind = .humanConfirmationRequired
        self.policyDecision = policyDecision
    }

    /// Derives one controlled requirement from either accepted policy trigger.
    ///
    /// This pure operation accepts only a `requireConfirmation` outcome or an `allow` outcome
    /// retaining the exact `requireConfirmation` obligation. It reads no clock, performs no
    /// validation or consumption, and never synthesizes an `allow` decision. For example:
    ///
    /// ```text
    /// 1.  Host freezes the Evaluation Input.
    /// 2.  Policy evaluation produces the exact original Decision.
    /// 3.  Core derives this Requirement from that Decision.
    /// 4.  Host selects a prospective Authorization binding.
    /// 5.  Core constructs the Challenge binding.
    /// 6.  Core constructs the Challenge.
    /// 7.  Host presents it and collects an explicit response.
    /// 8.  Confirmation Authority constructs an affirmative Artifact.
    /// 9.  Pure, non-consuming confirmation Validation produces Eligibility.
    /// 10. The confirmed issuer repeats every frozen issuance check.
    /// 11. The core constructs Phase 7 Authorization evidence.
    /// 12. The core constructs the final Consumption binding.
    /// 13. Pure, non-consuming Authorization Validation reconstructs that binding.
    /// 14. The Host atomically consumes the authorized action exactly once.
    /// 15. Only after successful Consumption may the Host execute it.
    /// ```
    public static func derive(from policyDecision: PolicyDecision) throws -> Self {
        let isConfirmationOutcome = policyDecision.outcome == .requireConfirmation
        let isObligatedAllow =
            policyDecision.outcome == .allow
            && policyDecision.obligations.contains(.requireConfirmation)

        guard isConfirmationOutcome || isObligatedAllow else {
            throw Phase7Failure.make(.decisionIneligible, field: .policy)
        }

        return Self(policyDecision: policyDecision)
    }
}
