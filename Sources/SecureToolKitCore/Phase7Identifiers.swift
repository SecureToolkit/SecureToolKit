private func validatePhase7Identifier(_ value: String, field: Phase7Field) throws {
    let bytes = value.utf8
    guard
        !bytes.isEmpty,
        bytes.count <= Phase7Limits.maximumIdentifierLength,
        let first = bytes.first,
        let last = bytes.last,
        isPhase7LowercaseASCIIAlphanumeric(first),
        isPhase7LowercaseASCIIAlphanumeric(last),
        bytes.allSatisfy({ isPhase7LowercaseASCIIAlphanumeric($0) || $0 == 0x2D })
    else {
        throw Phase7Failure.make(.invalidIdentifier, field: field)
    }
}

private func isPhase7LowercaseASCIIAlphanumeric(_ byte: UInt8) -> Bool {
    (byte >= 0x61 && byte <= 0x7A) || (byte >= 0x30 && byte <= 0x39)
}

/// Exact caller-supplied identity for one Confirmation Challenge.
public struct ConfirmationChallengeID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates identity syntax without reserving or issuing a Challenge.
    public init(validating rawValue: String) throws {
        try validatePhase7Identifier(rawValue, field: .identifier)
        self.rawValue = rawValue
    }

    /// Orders exact identities by ASCII byte order.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Exact caller-supplied identity for one Confirmation.
public struct ConfirmationID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates identity syntax without creating Confirmation evidence.
    public init(validating rawValue: String) throws {
        try validatePhase7Identifier(rawValue, field: .identifier)
        self.rawValue = rawValue
    }

    /// Orders exact identities by ASCII byte order.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Exact identity for one Host presentation-evidence record.
public struct ConfirmationPresentationEvidenceID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates identity syntax without creating presentation evidence.
    public init(validating rawValue: String) throws {
        try validatePhase7Identifier(rawValue, field: .identifier)
        self.rawValue = rawValue
    }

    /// Orders exact identities by ASCII byte order.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Exact identity for one Confirmation Authority evidence record.
public struct ConfirmationAuthorityEvidenceID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates identity syntax without creating authority evidence.
    public init(validating rawValue: String) throws {
        try validatePhase7Identifier(rawValue, field: .identifier)
        self.rawValue = rawValue
    }

    /// Orders exact identities by ASCII byte order.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Exact caller-supplied identity for one Phase 7 Authorization.
public struct Phase7AuthorizationID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates identity syntax without issuing Authorization.
    public init(validating rawValue: String) throws {
        try validatePhase7Identifier(rawValue, field: .identifier)
        self.rawValue = rawValue
    }

    /// Orders exact identities by ASCII byte order.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Exact correlation identity for future Phase 7 replay detection.
public struct Phase7ReplayID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates identity syntax without reserving or consuming it.
    public init(validating rawValue: String) throws {
        try validatePhase7Identifier(rawValue, field: .replayIdentity)
        self.rawValue = rawValue
    }

    /// Orders exact identities by ASCII byte order.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Exact correlation identity for future atomic Phase 7 Consumption.
public struct Phase7ConsumptionID: Sendable, Hashable, Comparable {
    /// The validated lowercase ASCII value.
    public let rawValue: String

    /// Validates identity syntax without recording Consumption.
    public init(validating rawValue: String) throws {
        try validatePhase7Identifier(rawValue, field: .consumptionIdentity)
        self.rawValue = rawValue
    }

    /// Orders exact identities by ASCII byte order.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}
