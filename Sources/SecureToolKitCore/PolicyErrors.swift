/// Stable publication failures. No case carries attacker-controlled content.
public enum PolicyPublicationFailure: Sendable, Hashable {
    case invalidPolicyID
    case invalidPolicyVersion
    case invalidDecisionID
    case invalidRuleID
    case duplicatePolicy
    case duplicateRule
    case duplicateObligation
    case unsupportedCondition
    case unsupportedEffect
    case unsupportedObligation
    case emptyRuleSet
    case invalidConditionTree
    case excessiveDepth
    case excessiveRules
    case excessiveConditions
    case excessiveChildren
    case excessiveObligations
    case excessivePolicies
    case excessiveCapabilities
    case excessiveResources
    case emptyPredicateOperand
    case contradictoryRule
    case policyPublicationRejected
    case snapshotVersionMismatch
}

/// Privacy-safe typed failure from all-or-nothing policy publication.
public struct PolicyPublicationError: Sendable, Hashable, Error {
    /// Stable publication rejection category.
    public let reason: PolicyPublicationFailure
    /// Applicable public bound, without rejected content.
    public let limit: Int?

    static func make(_ reason: PolicyPublicationFailure, limit: Int? = nil) -> Self {
        Self(reason: reason, limit: limit)
    }
}

/// Stable evaluator misuse failures; normal policy absence is a deny decision.
public enum PolicyEvaluationFailure: Sendable, Hashable {
    case missingPolicy
    case unknownPolicy
    case retiredPolicy
    case unsupportedPolicyVersion
    case unsupportedEvaluationInputVersion
    case conditionIndeterminate
    case policyInputMismatch
    case hostAuthorityDomainMismatch
    case evaluationLimitExceeded
}

/// Privacy-safe failure when evaluation cannot safely return a complete decision.
public struct PolicyEvaluationError: Sendable, Hashable, Error {
    /// Stable evaluator failure category.
    public let reason: PolicyEvaluationFailure
    /// Applicable public bound, without input content.
    public let limit: Int?
}

/// Deterministic Phase 5 structural limits. Values beyond them reject, never truncate.
public enum PolicyLimits: Sendable {
    /// Maximum UTF-8 bytes in a Phase 5 identifier.
    public static let maximumIdentifierLength = 64
    /// Maximum policies in one immutable snapshot.
    public static let maximumPoliciesPerSnapshot = 32
    /// Maximum aggregate rules across one immutable snapshot.
    public static let maximumRulesPerSnapshot = 512
    /// Maximum aggregate condition nodes across one immutable snapshot.
    public static let maximumConditionNodesPerSnapshot = 8_192
    /// Maximum rules in one policy definition.
    public static let maximumRulesPerPolicy = 128
    /// Maximum total nodes in one rule condition.
    public static let maximumConditionNodesPerRule = 64
    /// Maximum root-inclusive condition depth.
    public static let maximumConditionDepth = 8
    /// Maximum children of one `all` or `any` condition.
    public static let maximumChildrenPerCondition = 16
    /// Maximum inert obligation declarations on one rule.
    public static let maximumObligationsPerRule = 8
    /// Maximum unique obligation declarations in one decision.
    public static let maximumObligationsPerDecision = 128
    /// Maximum stable reasons in one decision.
    public static let maximumReasonsPerDecision = 128
    /// Maximum matched rule identities in one decision.
    public static let maximumMatchedRules = 128
    /// Maximum exact resource identifiers in one policy constraint.
    public static let maximumResourcesPerConstraint = 32
    /// Maximum closed capabilities in one policy constraint.
    public static let maximumCapabilitiesPerConstraint = 16
    /// Maximum explicit evaluation age accepted by a freshness obligation.
    public static let maximumEvaluationAgeSeconds: UInt64 = 3_600
}

enum PolicyValidation {
    static func validateIdentifier(
        _ value: String,
        reason: PolicyPublicationFailure
    ) throws {
        let bytes = value.utf8
        guard
            !bytes.isEmpty, bytes.count <= PolicyLimits.maximumIdentifierLength,
            let first = bytes.first, let last = bytes.last,
            isAlphaNumeric(first), isAlphaNumeric(last),
            bytes.allSatisfy({ isAlphaNumeric($0) || $0 == 0x2D })
        else {
            throw PolicyPublicationError.make(reason, limit: PolicyLimits.maximumIdentifierLength)
        }
    }

    static func validateGeneration(
        _ value: String,
        reason: PolicyPublicationFailure
    ) throws -> UInt64 {
        guard !value.isEmpty, value.first != "0", value.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }),
            let result = UInt64(value), result > 0
        else { throw PolicyPublicationError.make(reason) }
        return result
    }

    private static func isAlphaNumeric(_ byte: UInt8) -> Bool {
        (byte >= 97 && byte <= 122) || (byte >= 48 && byte <= 57)
    }
}
