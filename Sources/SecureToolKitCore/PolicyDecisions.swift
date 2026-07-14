/// A minimal, caller-supplied reason-code shell for a policy decision.
///
/// Phase 1 defines no policy language, reason taxonomy, or evaluation behavior.
/// The value may be untrusted and grants no authority. Stable reason semantics
/// are completed in Phase 5.
public struct PolicyReasonCode: Sendable, Hashable {
    /// The caller-supplied, non-normative reason value.
    public let rawValue: String

    /// Creates an unvalidated reason code.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// Non-authoritative evidence describing a policy outcome category.
///
/// Any caller can construct this Phase 1 shell, so it must be treated as
/// untrusted. It is not an `Authorization`, cannot be converted into one, and
/// cannot execute anything. Deterministic policy evaluation is completed in
/// Phase 5; authorization issuance is completed separately in Phase 6.
public struct PolicyDecision: Sendable, Hashable {
    /// The architectural categories a future policy engine may produce.
    public enum Outcome: Sendable, Hashable {
        /// Policy evaluation denied the proposal.
        case deny

        /// Policy evaluation requires a separately bound host confirmation.
        case requireConfirmation

        /// Policy evaluation permits future authorization issuance checks.
        case allow
    }

    /// The caller-supplied decision correlation identifier.
    public let id: DecisionID

    /// The claimed policy identifier.
    public let policyID: PolicyID

    /// The claimed policy version.
    public let policyVersion: PolicyVersion

    /// The claimed outcome; Phase 1 does not evaluate it.
    public let outcome: Outcome

    /// The claimed, non-normative reason code.
    public let reason: PolicyReasonCode

    /// Creates non-authoritative decision evidence without evaluating policy.
    public init(
        id: DecisionID,
        policyID: PolicyID,
        policyVersion: PolicyVersion,
        outcome: Outcome,
        reason: PolicyReasonCode
    ) {
        self.id = id
        self.policyID = policyID
        self.policyVersion = policyVersion
        self.outcome = outcome
        self.reason = reason
    }
}
