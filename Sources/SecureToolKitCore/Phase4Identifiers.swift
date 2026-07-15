/// A bounded identifier for one authenticated security-context snapshot.
public struct ContextID: Sendable, Hashable, Comparable {
    /// The exact validated lowercase ASCII value.
    public let rawValue: String

    /// Validates an exact host-supplied context identifier.
    public init(validating rawValue: String) throws {
        try Phase4Validation.validateIdentifier(rawValue)
        self.rawValue = rawValue
    }

    /// Orders identifiers by exact ASCII byte order.
    public static func < (lhs: ContextID, rhs: ContextID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// A bounded identifier for one host attestation authority.
public struct HostAuthorityID: Sendable, Hashable, Comparable {
    /// The exact validated lowercase ASCII value.
    public let rawValue: String

    /// Validates an exact host-configured authority identifier.
    public init(validating rawValue: String) throws {
        try Phase4Validation.validateIdentifier(rawValue)
        self.rawValue = rawValue
    }

    /// Orders identifiers by exact ASCII byte order.
    public static func < (lhs: HostAuthorityID, rhs: HostAuthorityID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// A bounded identifier for one structured host attestation.
public struct HostAttestationID: Sendable, Hashable, Comparable {
    /// The exact validated lowercase ASCII value.
    public let rawValue: String

    /// Validates an exact host-supplied attestation identifier.
    public init(validating rawValue: String) throws {
        try Phase4Validation.validateIdentifier(rawValue)
        self.rawValue = rawValue
    }

    /// Orders identifiers by exact ASCII byte order.
    public static func < (lhs: HostAttestationID, rhs: HostAttestationID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// A bounded identifier for one provenance record.
public struct ProvenanceID: Sendable, Hashable, Comparable {
    /// The exact validated lowercase ASCII value.
    public let rawValue: String

    /// Validates an exact privacy-safe provenance identifier.
    public init(validating rawValue: String) throws {
        try Phase4Validation.validateIdentifier(rawValue)
        self.rawValue = rawValue
    }

    /// Orders identifiers by exact ASCII byte order.
    public static func < (lhs: ProvenanceID, rhs: ProvenanceID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// A bounded identifier for one influence record.
public struct InfluenceID: Sendable, Hashable, Comparable {
    /// The exact validated lowercase ASCII value.
    public let rawValue: String

    /// Validates an exact privacy-safe influence identifier.
    public init(validating rawValue: String) throws {
        try Phase4Validation.validateIdentifier(rawValue)
        self.rawValue = rawValue
    }

    /// Orders identifiers by exact ASCII byte order.
    public static func < (lhs: InfluenceID, rhs: InfluenceID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// A bounded identity for one influence collector's declared visibility boundary.
public struct CollectionBoundaryID: Sendable, Hashable, Comparable {
    /// The exact validated lowercase ASCII value.
    public let rawValue: String

    /// Validates an exact host-defined collection-boundary identifier.
    public init(validating rawValue: String) throws {
        try Phase4Validation.validateIdentifier(rawValue)
        self.rawValue = rawValue
    }

    /// Orders identifiers by exact ASCII byte order.
    public static func < (lhs: CollectionBoundaryID, rhs: CollectionBoundaryID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// A bounded identifier for one host-attested delegation statement.
public struct DelegationID: Sendable, Hashable, Comparable {
    /// The exact validated lowercase ASCII value.
    public let rawValue: String

    /// Validates an exact host-defined delegation identifier.
    public init(validating rawValue: String) throws {
        try Phase4Validation.validateIdentifier(rawValue)
        self.rawValue = rawValue
    }

    /// Orders identifiers by exact ASCII byte order.
    public static func < (lhs: DelegationID, rhs: DelegationID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// A bounded privacy-safe reference to evidence stored outside SecureToolKit.
///
/// It contains no prompt, document, secret, URL, token, or executable location.
public struct EvidenceReferenceID: Sendable, Hashable, Comparable {
    /// The exact validated lowercase ASCII value.
    public let rawValue: String

    /// Validates an exact host-owned evidence reference.
    public init(validating rawValue: String) throws {
        try Phase4Validation.validateIdentifier(rawValue)
        self.rawValue = rawValue
    }

    /// Orders references by exact ASCII byte order.
    public static func < (lhs: EvidenceReferenceID, rhs: EvidenceReferenceID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Explicit host-supplied seconds from the Unix epoch.
///
/// This value does not read or authenticate time. Phase 4 only compares values
/// explicitly supplied by the host; trusted-time infrastructure is deferred.
public struct EpochSeconds: Sendable, Hashable, Comparable {
    /// The bounded unsigned Unix-epoch second.
    public let value: UInt64

    /// Validates a host-supplied second without reading a clock.
    public init(_ value: UInt64) throws {
        guard value <= Phase4Limits.maximumEpochSecond else {
            throw Phase4Error.make(
                .resourceLimitExceeded,
                field: .validity,
                limit: Int(Phase4Limits.maximumEpochSecond)
            )
        }
        self.value = value
    }

    /// Compares exact integer seconds.
    public static func < (lhs: EpochSeconds, rhs: EpochSeconds) -> Bool {
        lhs.value < rhs.value
    }
}

/// A deterministic validity interval over explicit host-supplied epoch seconds.
///
/// `notBefore` is inclusive and `expiresAt` is exclusive. Construction proves
/// only structural consistency, not that the supplied time is trustworthy.
public struct ValidityWindow: Sendable, Hashable {
    /// When the fact was issued according to the host claim.
    public let issuedAt: EpochSeconds
    /// The inclusive first second at which the fact may be used.
    public let notBefore: EpochSeconds
    /// The exclusive first second at which the fact is expired.
    public let expiresAt: EpochSeconds

    /// Validates a nonempty, consistently ordered interval.
    public init(
        issuedAt: EpochSeconds,
        notBefore: EpochSeconds,
        expiresAt: EpochSeconds
    ) throws {
        guard issuedAt <= notBefore, notBefore < expiresAt else {
            throw Phase4Error.make(.invalidValidityWindow, field: .validity)
        }
        self.issuedAt = issuedAt
        self.notBefore = notBefore
        self.expiresAt = expiresAt
    }
}

/// An explicit session binding shared by intent, context, and attestations.
///
/// Session independence is an exact state, not a wildcard over sessions.
public enum SecuritySessionBinding: Sendable, Hashable {
    /// The fact is bound to one exact authenticated session.
    case session(SessionID)
    /// The fact is explicitly independent of a session and remains context-bound.
    case sessionIndependent
}

/// The only authenticated-intent representation version understood in Phase 4.
public enum IntentVersion: Sendable, Hashable {
    /// The closed Phase 4 structured intent format.
    case v1

    /// The canonical positive generation.
    public var generation: UInt16 { 1 }

    /// Rejects every generation not explicitly understood.
    public init(validating generation: UInt16) throws {
        guard generation == 1 else {
            throw Phase4Error.make(.unsupportedVersion, field: .version)
        }
        self = .v1
    }
}

/// The only security-context representation version understood in Phase 4.
public enum SecurityContextVersion: Sendable, Hashable {
    /// The closed Phase 4 security-context format.
    case v1

    /// The canonical positive generation.
    public var generation: UInt16 { 1 }

    /// Rejects every generation not explicitly understood.
    public init(validating generation: UInt16) throws {
        guard generation == 1 else {
            throw Phase4Error.make(.unsupportedVersion, field: .version)
        }
        self = .v1
    }
}

/// The only EvaluationInput representation version understood in Phase 4.
public enum EvaluationInputVersion: Sendable, Hashable {
    /// The closed Phase 4 evaluation-input format.
    case v1

    /// The canonical positive generation.
    public var generation: UInt16 { 1 }

    /// Rejects every generation not explicitly understood.
    public init(validating generation: UInt16) throws {
        guard generation == 1 else {
            throw Phase4Error.make(.unsupportedVersion, field: .version)
        }
        self = .v1
    }
}

enum Phase4Validation {
    static func validateIdentifier(_ value: String) throws {
        let bytes = value.utf8
        guard
            !bytes.isEmpty,
            bytes.count <= Phase4Limits.maximumIdentifierLength,
            let first = bytes.first,
            let last = bytes.last,
            isLowercaseASCIIAlphanumeric(first),
            isLowercaseASCIIAlphanumeric(last),
            bytes.allSatisfy({ isLowercaseASCIIAlphanumeric($0) || $0 == 0x2D })
        else {
            throw Phase4Error.make(
                .invalidIdentifier,
                field: .identifier,
                limit: Phase4Limits.maximumIdentifierLength
            )
        }
    }

    static func validateLegacyIdentifier(_ value: String, field: Phase4Field) throws {
        do {
            try validateIdentifier(value)
        } catch {
            throw Phase4Error.make(.invalidIdentifier, field: field)
        }
    }

    static func validate(_ window: ValidityWindow, at evaluationTime: EpochSeconds) throws {
        guard evaluationTime >= window.notBefore else {
            throw Phase4Error.make(.notYetValid, field: .validity)
        }
        guard evaluationTime < window.expiresAt else {
            throw Phase4Error.make(.expired, field: .validity)
        }
    }

    static func validateDisplayText(_ value: String?) throws {
        guard let value else { return }
        let bytes = value.utf8
        guard
            !bytes.isEmpty,
            bytes.count <= Phase4Limits.maximumDisplayTextLength,
            bytes.allSatisfy({ $0 >= 0x20 && $0 <= 0x7E })
        else {
            throw Phase4Error.make(
                .invalidIntent,
                field: .intentScope,
                limit: Phase4Limits.maximumDisplayTextLength
            )
        }
    }
}

private func isLowercaseASCIIAlphanumeric(_ byte: UInt8) -> Bool {
    (byte >= 0x61 && byte <= 0x7A) || (byte >= 0x30 && byte <= 0x39)
}
