/// Exact caller-supplied identity for one controlled authorization artifact.
///
/// The identifier is correlation and replay-binding data, not authenticity,
/// authority, randomness, storage, or proof of consumption.
public struct AuthorizationID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates identifier syntax without creating an authorization.
    public init(validating rawValue: String) throws {
        try AuthorizationValidation.validateIdentifier(
            rawValue,
            reason: .invalidIdentifier,
            field: .identifier
        )
        self.rawValue = rawValue
    }

    /// Orders exact identifiers by ASCII byte order.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Exact caller-supplied identity for replay detection by a future host store.
public struct AuthorizationReplayID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates replay identity syntax without reserving or consuming it.
    public init(validating rawValue: String) throws {
        try AuthorizationValidation.validateIdentifier(
            rawValue,
            reason: .invalidReplayIdentity,
            field: .replay
        )
        self.rawValue = rawValue
    }

    /// Orders exact identifiers by ASCII byte order.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Exact identity for one future atomic consumption attempt.
public struct AuthorizationConsumptionID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates correlation syntax without recording consumption.
    public init(validating rawValue: String) throws {
        try AuthorizationValidation.validateIdentifier(
            rawValue,
            reason: .invalidConsumptionIdentity,
            field: .consumption
        )
        self.rawValue = rawValue
    }

    /// Orders exact identifiers by ASCII byte order.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// The only authorization representation version understood in Phase 6.
public enum AuthorizationVersion: Sendable, Hashable {
    /// Closed Phase 6 structural artifact version.
    case v1

    /// Canonical positive generation.
    public var generation: UInt16 { 1 }

    /// Rejects every unsupported generation.
    public init(validating generation: UInt16) throws {
        guard generation == 1 else {
            throw AuthorizationError.make(.unsupportedVersion, field: .version)
        }
        self = .v1
    }
}

/// Positive generation binding one authorization to an intent renewal.
public struct AuthorizationGeneration: Sendable, Hashable, Comparable {
    /// The exact positive generation.
    public let generation: UInt64

    /// Validates a positive explicit generation without inferring a latest value.
    public init(_ generation: UInt64) throws {
        guard generation > 0 else {
            throw AuthorizationError.make(.generationMismatch, field: .generation)
        }
        self.generation = generation
    }

    /// Orders generations numerically.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.generation < rhs.generation }
}
