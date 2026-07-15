/// An exact bounded identity for one policy.
public struct PolicyID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates an administrative policy identifier without publishing it.
    public init(validating rawValue: String) throws {
        try PolicyValidation.validateIdentifier(rawValue, reason: .invalidPolicyID)
        self.rawValue = rawValue
    }

    /// Orders exact identifiers by ASCII byte order.
    public static func < (lhs: PolicyID, rhs: PolicyID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// A canonical positive policy generation used only for exact lookup.
public struct PolicyVersion: Sendable, Hashable, Comparable {
    /// The exact positive generation.
    public let generation: UInt64

    /// Its canonical decimal representation.
    public var rawValue: String { String(generation) }

    /// Validates an explicit positive generation.
    public init(generation: UInt64) throws {
        guard generation > 0 else { throw PolicyPublicationError.make(.invalidPolicyVersion) }
        self.generation = generation
    }

    /// Validates canonical positive decimal text.
    public init(validating rawValue: String) throws {
        generation = try PolicyValidation.validateGeneration(
            rawValue, reason: .invalidPolicyVersion)
    }

    /// Orders exact numeric generations.
    public static func < (lhs: PolicyVersion, rhs: PolicyVersion) -> Bool {
        lhs.generation < rhs.generation
    }
}

/// An exact bounded identity for an immutable policy snapshot lineage.
public struct PolicySnapshotID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates an administrative snapshot identity.
    public init(validating rawValue: String) throws {
        try PolicyValidation.validateIdentifier(rawValue, reason: .invalidPolicyID)
        self.rawValue = rawValue
    }

    /// Orders exact identifiers by ASCII byte order.
    public static func < (lhs: PolicySnapshotID, rhs: PolicySnapshotID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// A canonical positive policy-snapshot generation.
public struct PolicySnapshotVersion: Sendable, Hashable, Comparable {
    /// The exact positive snapshot generation.
    public let generation: UInt64

    /// Validates an explicit positive snapshot generation.
    public init(_ generation: UInt64) throws {
        guard generation > 0 else { throw PolicyPublicationError.make(.snapshotVersionMismatch) }
        self.generation = generation
    }

    /// Orders exact numeric generations.
    public static func < (lhs: PolicySnapshotVersion, rhs: PolicySnapshotVersion) -> Bool {
        lhs.generation < rhs.generation
    }
}

/// An exact bounded identity for one rule within a policy version.
public struct PolicyRuleID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates an exact rule identity.
    public init(validating rawValue: String) throws {
        try PolicyValidation.validateIdentifier(rawValue, reason: .invalidRuleID)
        self.rawValue = rawValue
    }

    /// Orders exact identifiers by ASCII byte order.
    public static func < (lhs: PolicyRuleID, rhs: PolicyRuleID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Caller-supplied correlation for a decision; it does not prove authenticity.
public struct DecisionID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII correlation value.
    public let rawValue: String

    /// Validates correlation syntax without creating a decision.
    public init(validating rawValue: String) throws {
        try PolicyValidation.validateIdentifier(rawValue, reason: .invalidDecisionID)
        self.rawValue = rawValue
    }

    /// Orders exact correlation identifiers by ASCII byte order.
    public static func < (lhs: DecisionID, rhs: DecisionID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
