/// Closed terminal evidence from deterministic policy evaluation.
public enum PolicyOutcome: Sendable, Hashable {
    case deny
    case requireConfirmation
    case allow
}

/// The only Phase 5 decision representation understood by this library version.
public enum PolicyDecisionVersion: Sendable, Hashable {
    case v1

    /// The canonical positive generation.
    public var generation: UInt16 { 1 }
}

/// Exact identity of the requested policy within one immutable snapshot.
public struct PolicyDecisionBinding: Sendable, Hashable {
    /// Complete exact immutable snapshot content and host-domain identity.
    public let snapshot: PolicySnapshot
    /// The exact immutable snapshot identity.
    public let snapshotID: PolicySnapshotID
    /// The exact immutable snapshot generation.
    public let snapshotVersion: PolicySnapshotVersion
    /// The exact requested policy identity.
    public let policyID: PolicyID
    /// The exact requested policy generation.
    public let policyVersion: PolicyVersion
    /// Complete exact policy content when the requested policy exists.
    public let policyDefinition: PolicyDefinition?

    init(
        snapshot: PolicySnapshot,
        policyID: PolicyID,
        policyVersion: PolicyVersion,
        policyDefinition: PolicyDefinition?
    ) {
        self.snapshot = snapshot
        snapshotID = snapshot.id
        snapshotVersion = snapshot.version
        self.policyID = policyID
        self.policyVersion = policyVersion
        self.policyDefinition = policyDefinition
    }
}

/// Immutable, non-authoritative evidence produced only by `PolicyEvaluator`.
///
/// There is no public initializer. Even `.allow` is not an `Authorization`, is
/// not proof of entitlement, and cannot confirm or execute anything. Phase 6
/// may consume this exact evidence while independently enforcing its contract.
public struct PolicyDecision: Sendable, Hashable {
    /// The closed decision representation version.
    public let version: PolicyDecisionVersion
    /// Caller-supplied correlation with no authenticity meaning.
    public let id: DecisionID
    /// Exact snapshot and policy identity binding.
    public let binding: PolicyDecisionBinding
    /// The complete immutable validated Phase 4 input.
    public let evaluationInput: EvaluationInput
    /// The closed non-authoritative terminal outcome.
    public let outcome: PolicyOutcome
    /// Unique stable reasons in deterministic corpus order.
    public let reasons: [PolicyReasonCode]
    /// Every matched rule identity in exact sorted order.
    public let matchedRuleIDs: [PolicyRuleID]
    /// Requested capabilities surviving every matched non-deny ceiling.
    public let constrainedCapabilities: [CapabilityID]
    /// Requested resources surviving every matched non-deny ceiling.
    public let constrainedResources: [ResourceID]
    /// Unique inert declarations in deterministic order.
    public let obligations: [PolicyObligation]

    private init(
        id: DecisionID,
        binding: PolicyDecisionBinding,
        evaluationInput: EvaluationInput,
        outcome: PolicyOutcome,
        reasons: [PolicyReasonCode],
        matchedRuleIDs: [PolicyRuleID],
        constrainedCapabilities: [CapabilityID],
        constrainedResources: [ResourceID],
        obligations: [PolicyObligation]
    ) {
        version = .v1
        self.id = id
        self.binding = binding
        self.evaluationInput = evaluationInput
        self.outcome = outcome
        self.reasons = reasons
        self.matchedRuleIDs = matchedRuleIDs
        self.constrainedCapabilities = constrainedCapabilities
        self.constrainedResources = constrainedResources
        self.obligations = obligations
    }

    static func evaluated(
        id: DecisionID,
        binding: PolicyDecisionBinding,
        evaluationInput: EvaluationInput,
        outcome: PolicyOutcome,
        reasons: [PolicyReasonCode],
        matchedRuleIDs: [PolicyRuleID],
        constrainedCapabilities: [CapabilityID],
        constrainedResources: [ResourceID],
        obligations: [PolicyObligation]
    ) -> Self {
        Self(
            id: id,
            binding: binding,
            evaluationInput: evaluationInput,
            outcome: outcome,
            reasons: reasons,
            matchedRuleIDs: matchedRuleIDs,
            constrainedCapabilities: constrainedCapabilities,
            constrainedResources: constrainedResources,
            obligations: obligations
        )
    }
}
